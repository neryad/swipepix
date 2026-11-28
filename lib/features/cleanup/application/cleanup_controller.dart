import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';

import '../../../core/data/local_store.dart';
import '../../gallery/application/gallery_controller.dart';
import '../../gallery/domain/gallery_repository.dart';

enum CleanupDecision { keep, markForDeletion }

class CleanupAction {
  const CleanupAction({required this.mediaId, required this.decision});

  final String mediaId;
  final CleanupDecision decision;
}

class DeleteOutcome {
  DeleteOutcome({
    required List<String> deleted,
    required List<String> remaining,
  }) : deleted = List.unmodifiable(deleted),
       remaining = List.unmodifiable(remaining);

  final List<String> deleted;
  final List<String> remaining;
}

enum CleanupSourceType { library, album }

class CleanupSource {
  const CleanupSource.library({this.sort = GallerySort.newest})
    : type = CleanupSourceType.library,
      albumId = null,
      albumName = null;

  const CleanupSource.album({
    required this.albumId,
    required this.albumName,
    this.sort = GallerySort.newest,
  }) : type = CleanupSourceType.album;

  final CleanupSourceType type;
  final String? albumId;
  final String? albumName;
  final GallerySort sort;
}

enum NextBatchResult { loaded, exhausted, failed }

class CleanupState {
  CleanupState({
    List<MediaAsset> photos = const [],
    this.index = 0,
    Set<String> pendingDeletion = const {},
    List<CleanupAction> history = const [],
    this.deleting = false,
    this.deleteFailed = false,
    this.restoring = false,
    this.restoreFailed = false,
    this.loadingNextBatch = false,
    this.hasMore = true,
    this.source = const CleanupSource.library(),
  }) : photos = List.unmodifiable(photos),
       pendingDeletion = Set.unmodifiable(pendingDeletion),
       history = List.unmodifiable(history);

  final List<MediaAsset> photos;
  final int index;
  final Set<String> pendingDeletion;
  final List<CleanupAction> history;
  final bool deleting;
  final bool deleteFailed;
  final bool restoring;
  final bool restoreFailed;
  final bool loadingNextBatch;
  final bool hasMore;
  final CleanupSource source;

  // Transient flags: deleting, restoring and loadingNextBatch are set true only
  // while their operation is in flight and cleared on completion/failure.
  // deleteFailed/restoreFailed persist across normal swipes? Current behaviour
  // clears them on _decide/undo/unmark and on successful transitions; they are
  // preserved by loadNextBatch. copyWith defaults to the current values.
  CleanupState copyWith({
    List<MediaAsset>? photos,
    int? index,
    Set<String>? pendingDeletion,
    List<CleanupAction>? history,
    bool? deleting,
    bool? deleteFailed,
    bool? restoring,
    bool? restoreFailed,
    bool? loadingNextBatch,
    bool? hasMore,
    CleanupSource? source,
  }) {
    return CleanupState(
      photos: photos ?? this.photos,
      index: index ?? this.index,
      pendingDeletion: pendingDeletion ?? this.pendingDeletion,
      history: history ?? this.history,
      deleting: deleting ?? this.deleting,
      deleteFailed: deleteFailed ?? this.deleteFailed,
      restoring: restoring ?? this.restoring,
      restoreFailed: restoreFailed ?? this.restoreFailed,
      loadingNextBatch: loadingNextBatch ?? this.loadingNextBatch,
      hasMore: hasMore ?? this.hasMore,
      source: source ?? this.source,
    );
  }

  MediaAsset? get current => index < photos.length ? photos[index] : null;
  bool get hasSession => photos.isNotEmpty;
  bool get hasUnreviewed => current != null;
  bool get isComplete => photos.isNotEmpty && index >= photos.length;
  bool get canUndo => history.isNotEmpty && !deleting && !loadingNextBatch;
  List<MediaAsset> get pendingMedia => photos
      .where((photo) => pendingDeletion.contains(photo.id))
      .toList(growable: false);
}

final cleanupProvider = NotifierProvider<CleanupController, CleanupState>(
  CleanupController.new,
);

class CleanupController extends Notifier<CleanupState>
    with WidgetsBindingObserver {
  Future<void> _writeQueue = Future.value();
  Timer? _progressTimer;
  bool _progressDirty = false;
  late LocalStore _store;
  CleanupState _cachedState = CleanupState();

  @override
  set state(CleanupState value) {
    super.state = value;
    _cachedState = value;
  }

  @override
  CleanupState build() {
    _store = ref.read(localStoreProvider);
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
      _flushProgress();
      _progressTimer?.cancel();
      _progressTimer = null;
    });
    final initial = _decodeSession();
    _cachedState = initial;
    return initial;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _flushProgress();
    }
  }

  void start(
    Iterable<MediaAsset> photos, {
    CleanupSource source = const CleanupSource.library(),
  }) {
    final unique = <String, MediaAsset>{
      for (final photo in photos) photo.id: photo,
    };
    state = CleanupState(
      photos: unique.values.toList(growable: false),
      source: source,
    );
    _persistAll();
  }

  void keep() => _decide(CleanupDecision.keep);

  void markForDeletion() => _decide(CleanupDecision.markForDeletion);

  void _decide(CleanupDecision decision) {
    final photo = state.current;
    if (photo == null || state.deleting || state.restoring) return;
    final pending = {...state.pendingDeletion};
    if (decision == CleanupDecision.markForDeletion) {
      pending.add(photo.id);
    }
    state = state.copyWith(
      index: state.index + 1,
      pendingDeletion: pending,
      history: [
        ...state.history,
        CleanupAction(mediaId: photo.id, decision: decision),
      ],
      deleting: false,
      deleteFailed: false,
      restoring: false,
      restoreFailed: false,
      loadingNextBatch: false,
    );
    _persistProgress();
  }

  void undo() {
    if (state.restoring || !state.canUndo) return;
    final last = state.history.last;
    final pending = {...state.pendingDeletion};
    if (last.decision == CleanupDecision.markForDeletion) {
      pending.remove(last.mediaId);
    }
    state = state.copyWith(
      index: state.index - 1,
      pendingDeletion: pending,
      history: state.history.sublist(0, state.history.length - 1),
      deleting: false,
      deleteFailed: false,
      restoring: false,
      restoreFailed: false,
      loadingNextBatch: false,
    );
    _persistProgress();
  }

  void unmark(String id) {
    if (state.deleting ||
        state.restoring ||
        state.loadingNextBatch ||
        !state.pendingDeletion.contains(id)) {
      return;
    }
    state = state.copyWith(
      pendingDeletion: {...state.pendingDeletion}..remove(id),
      deleting: false,
      deleteFailed: false,
      restoring: false,
      restoreFailed: false,
      loadingNextBatch: false,
    );
    _persistProgress();
  }

  Future<bool> restore() async {
    if (!state.hasSession || state.restoring) return false;
    final saved = state;
    state = saved.copyWith(
      restoring: true,
      deleting: false,
      deleteFailed: false,
      restoreFailed: false,
      loadingNextBatch: false,
    );
    try {
      final access = await ref.read(galleryRepositoryProvider).access();
      if (!access.canRead) {
        state = saved.copyWith(
          restoreFailed: true,
          restoring: false,
          deleting: false,
          deleteFailed: false,
          loadingNextBatch: false,
        );
        return false;
      }
      final resolved = await ref
          .read(galleryRepositoryProvider)
          .resolveMedia(saved.photos.map((photo) => photo.id));
      final resolvedById = {for (final photo in resolved) photo.id: photo};
      final validIds = resolvedById.keys.toSet();
      final missingBeforeCurrent = saved.photos
          .take(saved.index)
          .where((photo) => !validIds.contains(photo.id))
          .length;
      final photos = saved.photos
          .where((photo) => validIds.contains(photo.id))
          .map((photo) {
            final current = resolvedById[photo.id]!;
            return MediaAsset(
              id: current.id,
              createdAt: current.createdAt,
              sizeBytes: photo.sizeBytes ?? current.sizeBytes,
              mediaType: current.mediaType,
              duration: current.duration,
            );
          })
          .toList(growable: false);
      if (photos.isEmpty) {
        discardSession();
        return false;
      }
      state = saved.copyWith(
        photos: photos,
        index: (saved.index - missingBeforeCurrent).clamp(0, photos.length),
        pendingDeletion: saved.pendingDeletion.intersection(validIds),
        history: saved.history
            .where((action) => validIds.contains(action.mediaId))
            .toList(growable: false),
        source: saved.source,
        restoring: false,
        deleting: false,
        deleteFailed: false,
        restoreFailed: false,
        loadingNextBatch: false,
      );
      _persistAll();
      return true;
    } catch (_) {
      state = saved.copyWith(
        restoreFailed: true,
        restoring: false,
        deleting: false,
        deleteFailed: false,
        loadingNextBatch: false,
      );
      return false;
    }
  }

  void discardSession() {
    _progressTimer?.cancel();
    _progressTimer = null;
    _progressDirty = false;
    state = CleanupState();
    _writeQueue = _writeQueue
        .then((_) => _store.remove(LocalStoreKeys.cleanupSession))
        .then((_) => _store.remove(LocalStoreKeys.cleanupSessionMedia))
        .then((_) => _store.remove(LocalStoreKeys.cleanupSessionProgress))
        .catchError((_) {});
  }

  Future<void> flushPersistence() {
    _flushProgress();
    return _writeQueue;
  }

  Future<NextBatchResult> loadNextBatch() async {
    if (!state.isComplete || state.loadingNextBatch || state.deleting) {
      return NextBatchResult.failed;
    }
    final completed = state;
    state = completed.copyWith(
      loadingNextBatch: true,
      deleting: false,
      restoring: false,
    );
    try {
      final next = switch (completed.source.type) {
        CleanupSourceType.album => await _nextAlbumPhotos(completed),
        CleanupSourceType.library => await _nextLibraryPhotos(completed),
      };
      if (next.isEmpty) {
        state = completed.copyWith(
          loadingNextBatch: false,
          deleting: false,
          restoring: false,
          hasMore: false,
        );
        return NextBatchResult.exhausted;
      }
      final batch = next
          .take(GalleryController.pageSize)
          .toList(growable: false);
      state = completed.copyWith(
        photos: [...completed.photos, ...batch],
        loadingNextBatch: false,
        deleting: false,
        restoring: false,
        hasMore: batch.length == GalleryController.pageSize,
      );
      _persistAll();
      return NextBatchResult.loaded;
    } catch (_) {
      state = completed.copyWith(
        loadingNextBatch: false,
        deleting: false,
        restoring: false,
      );
      return NextBatchResult.failed;
    }
  }

  Future<List<MediaAsset>> _nextLibraryPhotos(CleanupState completed) async {
    var gallery = ref.read(galleryProvider);
    var next = _unreviewedPhotos(completed, gallery.photos);
    while (next.isEmpty && gallery.hasMore) {
      final loadedBefore = gallery.photos.length;
      await ref.read(galleryProvider.notifier).loadMore();
      gallery = ref.read(galleryProvider);
      next = _unreviewedPhotos(completed, gallery.photos);
      if (gallery.failed || gallery.photos.length == loadedBefore) break;
    }
    return next;
  }

  Future<List<MediaAsset>> _nextAlbumPhotos(CleanupState completed) async {
    final albumId = completed.source.albumId;
    if (albumId == null) return const [];
    final loadedIds = completed.photos.map((photo) => photo.id).toSet();
    var offset = completed.photos.length;
    for (var attempts = 0; attempts < 4; attempts++) {
      final photos = await ref
          .read(galleryRepositoryProvider)
          .albumPageFrom(
            albumId,
            offset,
            GalleryController.pageSize,
            sort: completed.source.sort,
          );
      if (photos.isEmpty) return const [];
      final next = photos
          .where((photo) => !loadedIds.contains(photo.id))
          .toList(growable: false);
      if (next.isNotEmpty) return next;
      offset += GalleryController.pageSize;
    }
    return const [];
  }

  List<MediaAsset> _unreviewedPhotos(
    CleanupState completed,
    Iterable<MediaAsset> photos,
  ) {
    final reviewedIds = completed.photos.map((photo) => photo.id).toSet();
    return photos
        .where((photo) => !reviewedIds.contains(photo.id))
        .toList(growable: false);
  }

  Future<DeleteOutcome> deletePending() async {
    final requested = state.pendingDeletion.toList(growable: false);
    if (requested.isEmpty || state.deleting || state.loadingNextBatch) {
      return DeleteOutcome(deleted: const [], remaining: requested);
    }
    _flushProgress();
    state = state.copyWith(
      deleting: true,
      deleteFailed: false,
      restoring: false,
      restoreFailed: false,
      loadingNextBatch: false,
    );
    try {
      final access = await ref.read(galleryRepositoryProvider).access();
      if (!access.canRead) {
        state = state.copyWith(
          deleteFailed: true,
          deleting: false,
          restoring: false,
          restoreFailed: false,
          loadingNextBatch: false,
        );
        _flushProgress();
        return DeleteOutcome(deleted: const [], remaining: requested);
      }
      final returned = await ref
          .read(galleryRepositoryProvider)
          .deleteMedia(requested);
      final requestedSet = requested.toSet();
      final deleted = returned.where(requestedSet.contains).toSet();
      final remaining = requestedSet.difference(deleted);
      final deletedBeforeCurrent = state.photos
          .take(state.index)
          .where((photo) => deleted.contains(photo.id))
          .length;
      final remainingPhotos = state.photos
          .where((photo) => !deleted.contains(photo.id))
          .toList(growable: false);
      ref.read(galleryProvider.notifier).removeDeleted(deleted);
      final updated = state.copyWith(
        photos: remainingPhotos,
        index: state.index - deletedBeforeCurrent,
        pendingDeletion: remaining,
        history: state.history
            .where((action) => !deleted.contains(action.mediaId))
            .toList(growable: false),
        deleteFailed: remaining.isNotEmpty,
        deleting: false,
        restoring: false,
        restoreFailed: false,
        loadingNextBatch: false,
      );
      if (remaining.isEmpty && !updated.hasUnreviewed) {
        state = CleanupState();
        _clearStored();
      } else {
        state = updated;
        if (deleted.isNotEmpty) {
          _persistAll();
        } else {
          _flushProgress();
        }
      }
      return DeleteOutcome(
        deleted: deleted.toList(growable: false),
        remaining: remaining.toList(growable: false),
      );
    } catch (_) {
      state = state.copyWith(
        deleteFailed: true,
        deleting: false,
        restoring: false,
        restoreFailed: false,
        loadingNextBatch: false,
      );
      _flushProgress();
      return DeleteOutcome(deleted: const [], remaining: requested);
    }
  }

  void _persistMedia() {
    final payload = jsonEncode([
      for (final photo in _cachedState.photos) _encodeMediaAsset(photo),
    ]);
    _writeQueue = _writeQueue
        .then(
          (_) => _store.setString(LocalStoreKeys.cleanupSessionMedia, payload),
        )
        .catchError((_) {});
  }

  void _persistAll() {
    _progressTimer?.cancel();
    _progressTimer = null;
    _progressDirty = false;
    _persistMedia();
    _persistProgressNow();
  }

  void _persistProgress() {
    _progressDirty = true;
    _progressTimer?.cancel();
    _progressTimer = Timer(const Duration(milliseconds: 400), () {
      if (!_progressDirty) return;
      _progressDirty = false;
      _persistProgressNow();
    });
  }

  void _flushProgress() {
    _progressTimer?.cancel();
    _progressTimer = null;
    if (!_progressDirty || !_cachedState.hasSession) {
      _progressDirty = false;
      return;
    }
    _progressDirty = false;
    _persistProgressNow();
  }

  void _persistProgressNow() {
    if (!_cachedState.hasSession) {
      _progressDirty = false;
      return;
    }
    _progressDirty = false;
    final payload = jsonEncode({
      'version': 1,
      'mediaLength': _cachedState.photos.length,
      'index': _cachedState.index,
      'pending': _cachedState.pendingDeletion.toList(growable: false),
      'source': _encodeSource(_cachedState.source),
      'history': [
        for (final action in _cachedState.history)
          {'mediaId': action.mediaId, 'decision': action.decision.name},
      ],
    });
    _writeQueue = _writeQueue
        .then(
          (_) =>
              _store.setString(LocalStoreKeys.cleanupSessionProgress, payload),
        )
        .catchError((_) {});
  }

  void _clearStored() {
    _progressTimer?.cancel();
    _progressTimer = null;
    _progressDirty = false;
    _writeQueue = _writeQueue
        .then((_) => _store.remove(LocalStoreKeys.cleanupSession))
        .then((_) => _store.remove(LocalStoreKeys.cleanupSessionMedia))
        .then((_) => _store.remove(LocalStoreKeys.cleanupSessionProgress))
        .catchError((_) {});
  }

  Map<String, Object?> _encodeSource(CleanupSource source) => {
    'type': source.type.name,
    'albumId': source.albumId,
    'albumName': source.albumName,
    'sort': source.sort.name,
  };

  Map<String, Object> _encodeMediaAsset(MediaAsset photo) {
    final result = <String, Object>{
      'id': photo.id,
      'createdAt': photo.createdAt.millisecondsSinceEpoch,
    };
    final size = photo.sizeBytes;
    if (size != null) result['sizeBytes'] = size;
    if (photo.mediaType != MediaType.image) {
      result['mediaType'] = photo.mediaType.name;
    }
    final duration = photo.duration;
    if (duration != null) {
      result['durationSeconds'] = duration.inSeconds;
    }
    return result;
  }

  CleanupState _decodeSession() {
    final mediaRaw = _store.getString(LocalStoreKeys.cleanupSessionMedia);
    final progressRaw = _store.getString(LocalStoreKeys.cleanupSessionProgress);
    final oldRaw = _store.getString(LocalStoreKeys.cleanupSession);

    if (mediaRaw != null && progressRaw != null) {
      try {
        final mediaDecoded = jsonDecode(mediaRaw);
        final progressDecoded = jsonDecode(progressRaw);
        if (mediaDecoded is List &&
            progressDecoded is Map<String, dynamic> &&
            progressDecoded['mediaLength'] is num) {
          if ((progressDecoded['mediaLength'] as num).toInt() !=
              mediaDecoded.length) {
            _writeQueue = _writeQueue
                .then((_) => _store.remove(LocalStoreKeys.cleanupSessionMedia))
                .then(
                  (_) => _store.remove(LocalStoreKeys.cleanupSessionProgress),
                )
                .then((_) => _store.remove(LocalStoreKeys.cleanupSession))
                .catchError((_) {});
            return CleanupState();
          }
        }
      } catch (_) {}
      final split = _decodeSplit(mediaRaw, progressRaw);
      if (split != null) {
        _writeQueue = _writeQueue
            .then((_) => _store.remove(LocalStoreKeys.cleanupSession))
            .catchError((_) {});
        return split;
      }
      if (oldRaw != null) return _migrateFromLegacy(oldRaw);
      return CleanupState();
    }
    if (mediaRaw != null || progressRaw != null) {
      if (oldRaw != null) return _migrateFromLegacy(oldRaw);
      return CleanupState();
    }
    if (oldRaw != null) return _migrateFromLegacy(oldRaw);
    return CleanupState();
  }

  CleanupState? _decodeSplit(String mediaRaw, String progressRaw) {
    try {
      final mediaDecoded = jsonDecode(mediaRaw);
      if (mediaDecoded is! List) return null;
      final photos = <MediaAsset>[];
      for (final item in mediaDecoded) {
        if (item is! Map<String, dynamic>) continue;
        final id = item['id'];
        final createdAt = item['createdAt'];
        if (id is! String || createdAt is! num) continue;
        photos.add(
          MediaAsset(
            id: id,
            createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt.toInt()),
            sizeBytes: (item['sizeBytes'] as num?)?.toInt(),
            mediaType: _decodeMediaType(item['mediaType']),
            duration: _decodeDuration(item['durationSeconds']),
          ),
        );
      }
      if (photos.isEmpty) return null;
      final progressDecoded = jsonDecode(progressRaw);
      if (progressDecoded is! Map<String, dynamic> ||
          progressDecoded['version'] != 1) {
        return null;
      }
      final validIds = photos.map((photo) => photo.id).toSet();
      final pending = (progressDecoded['pending'] as List? ?? const [])
          .whereType<String>()
          .where(validIds.contains)
          .toSet();
      final history = <CleanupAction>[];
      for (final item in progressDecoded['history'] as List? ?? const []) {
        if (item is! Map<String, dynamic>) continue;
        final mediaId = item['mediaId'] ?? item['photoId'];
        final decisionName = item['decision'];
        if (mediaId is! String ||
            decisionName is! String ||
            !validIds.contains(mediaId)) {
          continue;
        }
        final decision = CleanupDecision.values
            .where((value) => value.name == decisionName)
            .firstOrNull;
        if (decision != null) {
          history.add(CleanupAction(mediaId: mediaId, decision: decision));
        }
      }
      final savedIndex = ((progressDecoded['index'] as num?)?.toInt() ?? 0)
          .clamp(0, photos.length)
          .toInt();
      return CleanupState(
        photos: photos,
        index: savedIndex,
        pendingDeletion: pending,
        history: history.take(savedIndex).toList(growable: false),
        source: _decodeSource(progressDecoded['source']),
      );
    } catch (_) {
      return null;
    }
  }

  CleanupState? _decodeLegacy(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> || decoded['version'] != 1) {
        return null;
      }
      final photos = <MediaAsset>[];
      final savedMedia =
          decoded['media'] as List? ?? decoded['photos'] as List? ?? const [];
      for (final item in savedMedia) {
        if (item is! Map<String, dynamic>) continue;
        final id = item['id'];
        final createdAt = item['createdAt'];
        if (id is! String || createdAt is! num) continue;
        photos.add(
          MediaAsset(
            id: id,
            createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt.toInt()),
            sizeBytes: (item['sizeBytes'] as num?)?.toInt(),
            mediaType: _decodeMediaType(item['mediaType']),
            duration: _decodeDuration(item['durationSeconds']),
          ),
        );
      }
      if (photos.isEmpty) return null;
      final validIds = photos.map((photo) => photo.id).toSet();
      final pending = (decoded['pending'] as List? ?? const [])
          .whereType<String>()
          .where(validIds.contains)
          .toSet();
      final history = <CleanupAction>[];
      for (final item in decoded['history'] as List? ?? const []) {
        if (item is! Map<String, dynamic>) continue;
        final mediaId = item['mediaId'] ?? item['photoId'];
        final decisionName = item['decision'];
        if (mediaId is! String ||
            decisionName is! String ||
            !validIds.contains(mediaId)) {
          continue;
        }
        final decision = CleanupDecision.values
            .where((value) => value.name == decisionName)
            .firstOrNull;
        if (decision != null) {
          history.add(CleanupAction(mediaId: mediaId, decision: decision));
        }
      }
      final savedIndex = ((decoded['index'] as num?)?.toInt() ?? 0)
          .clamp(0, photos.length)
          .toInt();
      return CleanupState(
        photos: photos,
        index: savedIndex,
        pendingDeletion: pending,
        history: history.take(savedIndex).toList(growable: false),
        source: _decodeSource(decoded['source']),
      );
    } catch (_) {
      return null;
    }
  }

  CleanupState _migrateFromLegacy(String raw) {
    final state = _decodeLegacy(raw);
    if (state == null) return CleanupState();
    _writeQueue = _writeQueue
        .then(
          (_) => _store.setString(
            LocalStoreKeys.cleanupSessionMedia,
            jsonEncode([
              for (final photo in state.photos) _encodeMediaAsset(photo),
            ]),
          ),
        )
        .then(
          (_) => _store.setString(
            LocalStoreKeys.cleanupSessionProgress,
            jsonEncode({
              'mediaLength': state.photos.length,
              'version': 1,
              'index': state.index,
              'pending': state.pendingDeletion.toList(growable: false),
              'source': _encodeSource(state.source),
              'history': [
                for (final action in state.history)
                  {'mediaId': action.mediaId, 'decision': action.decision.name},
              ],
            }),
          ),
        )
        .then((_) => _store.remove(LocalStoreKeys.cleanupSession))
        .catchError((_) {});
    return state;
  }

  MediaType _decodeMediaType(Object? raw) {
    if (raw is String) {
      return MediaType.values.where((value) => value.name == raw).firstOrNull ??
          MediaType.image;
    }
    return MediaType.image;
  }

  Duration? _decodeDuration(Object? raw) {
    if (raw is num && raw > 0) {
      return Duration(seconds: raw.toInt());
    }
    return null;
  }

  CleanupSource _decodeSource(Object? raw) {
    if (raw is! Map<String, dynamic>) return const CleanupSource.library();
    final sortName = raw['sort'];
    final sort =
        GallerySort.values
            .where((value) => value.name == sortName)
            .firstOrNull ??
        GallerySort.newest;
    if (raw['type'] == CleanupSourceType.album.name) {
      final albumId = raw['albumId'];
      final albumName = raw['albumName'];
      if (albumId is String && albumName is String) {
        return CleanupSource.album(
          albumId: albumId,
          albumName: albumName,
          sort: sort,
        );
      }
    }
    return CleanupSource.library(sort: sort);
  }
}
