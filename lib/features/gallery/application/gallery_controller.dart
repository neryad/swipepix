import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/data/local_store.dart';
import '../data/device_gallery_repository.dart';
import '../domain/gallery_repository.dart';

final galleryRepositoryProvider = Provider<GalleryRepository>(
  (ref) => DeviceGalleryRepository(),
);
final thumbnailProvider = FutureProvider.autoDispose.family<Uint8List?, String>(
  (ref, id) => ref.watch(galleryRepositoryProvider).thumbnail(id),
);
final mediaPreviewProvider = FutureProvider.autoDispose
    .family<Uint8List?, String>(
      (ref, id) => ref.watch(galleryRepositoryProvider).preview(id),
    );
final mediaFileProvider = FutureProvider.autoDispose.family<File?, String>(
  (ref, id) => ref.watch(galleryRepositoryProvider).mediaFile(id),
);
final galleryAlbumsProvider = FutureProvider.autoDispose<List<GalleryAlbum>>((
  ref,
) async {
  final repository = ref.watch(galleryRepositoryProvider);
  final access = await repository.access();
  if (!access.canRead) return const [];
  return repository.albums();
});
final galleryAlbumProvider = FutureProvider.autoDispose
    .family<GalleryAlbum?, String>((ref, id) async {
      final repository = ref.watch(galleryRepositoryProvider);
      final access = await repository.access();
      if (!access.canRead) return null;
      return repository.album(id);
    });

class AlbumPhotosState {
  const AlbumPhotosState({
    required this.albumId,
    this.photos = const [],
    this.loading = true,
    this.loadingMore = false,
    this.hasMore = true,
    this.error,
  });

  final String albumId;
  final List<MediaAsset> photos;
  final bool loading;
  final bool loadingMore;
  final bool hasMore;
  final Object? error;

  AlbumPhotosState copyWith({
    List<MediaAsset>? photos,
    bool? loading,
    bool? loadingMore,
    bool? hasMore,
    Object? error,
    bool clearError = false,
  }) {
    return AlbumPhotosState(
      albumId: albumId,
      photos: photos ?? this.photos,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      hasMore: hasMore ?? this.hasMore,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AlbumPhotosNotifier extends Notifier<AlbumPhotosState> {
  AlbumPhotosNotifier(this.albumId);

  final String albumId;

  @override
  AlbumPhotosState build() {
    Future.microtask(refresh);
    return AlbumPhotosState(albumId: albumId, loading: true);
  }

  GalleryRepository get _repository => ref.read(galleryRepositoryProvider);

  Future<void> refresh() async {
    state = state.copyWith(loading: true, loadingMore: false, clearError: true);
    try {
      final access = await _repository.access();
      if (!access.canRead) {
        state = state.copyWith(
          photos: const [],
          loading: false,
          hasMore: false,
        );
        return;
      }
      final page = await _repository.albumPageFrom(
        albumId,
        0,
        GalleryController.pageSize,
      );
      state = state.copyWith(
        photos: page,
        loading: false,
        hasMore: page.length == GalleryController.pageSize,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(loading: false, error: error);
    }
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    state = state.copyWith(loadingMore: true, clearError: true);
    try {
      final page = await _repository.albumPageFrom(
        albumId,
        state.photos.length,
        GalleryController.pageSize,
      );
      final byId = {
        for (final photo in [...state.photos, ...page]) photo.id: photo,
      };
      state = state.copyWith(
        photos: byId.values.toList(growable: false),
        loadingMore: false,
        hasMore: page.length == GalleryController.pageSize,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(loadingMore: false, error: error);
    }
  }
}

final galleryAlbumPhotosProvider = NotifierProvider.autoDispose
    .family<AlbumPhotosNotifier, AlbumPhotosState, String>(
      (id) => AlbumPhotosNotifier(id),
    );

final galleryProvider = NotifierProvider<GalleryController, GalleryState>(
  GalleryController.new,
);

class GalleryState {
  GalleryState({
    this.access = GalleryAccess.notDetermined,
    List<MediaAsset> photos = const [],
    this.busy = false,
    this.loadingMore = false,
    this.failed = false,
    this.hasMore = false,
    this.sort = GallerySort.newest,
    this.totalMediaCount,
  }) : photos = List.unmodifiable(photos);

  final GalleryAccess access;
  final List<MediaAsset> photos;
  final bool busy, loadingMore, failed, hasMore;
  final GallerySort sort;
  final int? totalMediaCount;

  // Transient flags (busy, loadingMore, failed) are cleared by every
  // successful or terminal transition; removeDeleted preserves them. Use
  // clearTotalMediaCount to set totalMediaCount back to null explicitly.
  GalleryState copyWith({
    GalleryAccess? access,
    List<MediaAsset>? photos,
    bool? busy,
    bool? loadingMore,
    bool? failed,
    bool? hasMore,
    GallerySort? sort,
    int? totalMediaCount,
    bool clearTotalMediaCount = false,
  }) {
    return GalleryState(
      access: access ?? this.access,
      photos: photos ?? this.photos,
      busy: busy ?? this.busy,
      loadingMore: loadingMore ?? this.loadingMore,
      failed: failed ?? this.failed,
      hasMore: hasMore ?? this.hasMore,
      sort: sort ?? this.sort,
      totalMediaCount: clearTotalMediaCount
          ? null
          : (totalMediaCount ?? this.totalMediaCount),
    );
  }
}

class GalleryController extends Notifier<GalleryState> {
  static const pageSize = 60;
  int _generation = 0;
  @override
  GalleryState build() {
    final savedSort = ref
        .read(localStoreProvider)
        .getString(LocalStoreKeys.gallerySort);
    final sort = GallerySort.values
        .where((value) => value.name == savedSort)
        .firstOrNull;
    return GalleryState(sort: sort ?? GallerySort.newest);
  }

  GalleryRepository get _repository => ref.read(galleryRepositoryProvider);
  Future<void> refreshIfChanged() async {
    if (state.busy || state.loadingMore) return;
    try {
      final access = await _repository.access();
      if (!ref.mounted) return;
      if (state.busy || state.loadingMore) return;
      final count = access.canRead ? await _repository.mediaCount() : null;
      if (!ref.mounted) return;
      if (access == state.access && count == state.totalMediaCount) return;
      await refresh();
    } catch (_) {
      // Background check: ignore errors silently.
    }
  }

  Future<void> refresh({bool request = false, bool manual = false}) async {
    final generation = ++_generation;
    final previousAccess = state.access;
    final previousCount = state.totalMediaCount;
    state = state.copyWith(busy: true, failed: false, loadingMore: false);
    try {
      final access = await _repository.access(request: request);
      final accessChanged = access != previousAccess;
      if (accessChanged) {
        ref.invalidate(thumbnailProvider);
      }
      final (photos, totalMediaCount) = access.canRead
          ? await (
              _repository.pageFrom(0, pageSize, sort: state.sort),
              _repository.mediaCount(),
            ).wait
          : (<MediaAsset>[], null);
      if (!ref.mounted || generation != _generation) return;
      if (manual || accessChanged || totalMediaCount != previousCount) {
        ref.invalidate(galleryAlbumsProvider);
      }
      state = state.copyWith(
        access: access,
        photos: photos,
        hasMore: photos.length == pageSize,
        sort: state.sort,
        busy: false,
        loadingMore: false,
        failed: false,
        clearTotalMediaCount: totalMediaCount == null,
        totalMediaCount: totalMediaCount,
      );
    } catch (_) {
      if (ref.mounted && generation == _generation) {
        state = state.copyWith(failed: true, busy: false, loadingMore: false);
      }
    }
  }

  Future<void> loadMore() async {
    if (state.busy ||
        state.loadingMore ||
        !state.hasMore ||
        !state.access.canRead) {
      return;
    }
    final before = state;
    final generation = _generation;
    state = before.copyWith(
      hasMore: true,
      loadingMore: true,
      failed: false,
      busy: false,
    );
    try {
      final access = await _repository.access();
      if (!ref.mounted || generation != _generation) return;
      if (access != before.access || !access.canRead) {
        await refresh();
        return;
      }
      final photos = await _repository.pageFrom(
        before.photos.length,
        pageSize,
        sort: before.sort,
      );
      if (!ref.mounted || generation != _generation) return;
      final byId = {
        for (final p in [...before.photos, ...photos]) p.id: p,
      };
      state = before.copyWith(
        access: access,
        photos: byId.values.toList(),
        hasMore: photos.length == pageSize,
        sort: before.sort,
        busy: false,
        loadingMore: false,
        failed: false,
      );
    } catch (_) {
      if (ref.mounted && generation == _generation) {
        state = before.copyWith(
          access: before.access,
          photos: before.photos,
          hasMore: true,
          failed: true,
          sort: before.sort,
          busy: false,
          loadingMore: false,
        );
      }
    }
  }

  Future<void> manageLimited() async {
    if (state.busy || state.access != GalleryAccess.limited) return;
    try {
      await _repository.manageLimited();
      await refresh(manual: true);
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(failed: true, busy: false, loadingMore: false);
      }
    }
  }

  Future<void> openSettings() async {
    try {
      await _repository.openSettings();
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(failed: true, busy: false, loadingMore: false);
      }
    }
  }

  void removeDeleted(Iterable<String> ids) {
    final deleted = ids.toSet();
    if (deleted.isEmpty) return;
    for (final id in deleted) {
      ref.invalidate(thumbnailProvider(id));
      ref.invalidate(mediaPreviewProvider(id));
    }
    ref.invalidate(galleryAlbumsProvider);
    ref.invalidate(galleryAlbumProvider);
    ref.invalidate(galleryAlbumPhotosProvider);
    state = state.copyWith(
      photos: state.photos
          .where((photo) => !deleted.contains(photo.id))
          .toList(),
      clearTotalMediaCount: state.totalMediaCount == null,
      totalMediaCount: state.totalMediaCount == null
          ? null
          : (state.totalMediaCount! - deleted.length).clamp(0, 1 << 31),
    );
  }

  Future<void> selectSort(GallerySort sort) async {
    if (state.busy || state.loadingMore || state.sort == sort) return;
    state = state.copyWith(sort: sort);
    unawaited(
      ref
          .read(localStoreProvider)
          .setString(LocalStoreKeys.gallerySort, sort.name)
          .catchError((_) {}),
    );
    await refresh();
  }
}
