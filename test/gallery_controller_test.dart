import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swipepix/features/gallery/application/gallery_controller.dart';
import 'package:swipepix/features/gallery/domain/gallery_repository.dart';

class FakeGallery implements GalleryRepository {
  GalleryAccess permission = GalleryAccess.authorized;
  int reads = 0;
  int requests = 0;
  int? fakeMediaCount = 1;
  int thumbnailCalls = 0;
  int mediaCountCalls = 0;
  int accessCalls = 0;
  bool fail = false;
  List<String>? deleteResult;
  int deleteCalls = 0;
  final List<GallerySort> requestedSorts = [];
  final Set<String> unavailableIds = {};
  List<GalleryAlbum> fakeAlbums = const [];
  int albumCalls = 0;
  Future<List<MediaAsset>> Function(String, int)? fetchAlbum;
  Future<List<MediaAsset>> Function(int)? fetch;
  @override
  Future<GalleryAccess> access({bool request = false}) async {
    if (request) requests++;
    accessCalls++;
    return permission;
  }

  @override
  Future<int?> mediaCount() async {
    mediaCountCalls++;
    return fakeMediaCount;
  }

  @override
  Future<List<GalleryAlbum>> albums({int? limit}) async {
    albumCalls++;
    return limit == null
        ? fakeAlbums
        : fakeAlbums.take(limit).toList(growable: false);
  }

  @override
  Future<GalleryAlbum?> album(String id) async =>
      fakeAlbums.where((album) => album.id == id).firstOrNull;

  @override
  Future<List<MediaAsset>> pageFrom(
    int offset,
    int size, {
    GallerySort sort = GallerySort.newest,
  }) async {
    reads++;
    requestedSorts.add(sort);
    if (fail) throw StateError('Unavailable');
    return fetch != null
        ? await fetch!(offset)
        : [MediaAsset(id: 'one', createdAt: DateTime(2026))];
  }

  @override
  Future<List<MediaAsset>> albumPageFrom(
    String albumId,
    int offset,
    int size, {
    GallerySort sort = GallerySort.newest,
  }) async {
    requestedSorts.add(sort);
    if (fail) throw StateError('Unavailable');
    return fetchAlbum != null
        ? await fetchAlbum!(albumId, offset)
        : [MediaAsset(id: '$albumId-one', createdAt: DateTime(2026))];
  }

  @override
  Future<Uint8List?> thumbnail(String id) async {
    thumbnailCalls++;
    return null;
  }

  @override
  Future<Uint8List?> preview(String id) async => null;
  @override
  Future<File?> mediaFile(String id) async => null;
  @override
  Future<List<MediaAsset>> resolveMedia(Iterable<String> ids) async => ids
      .where((id) => !unavailableIds.contains(id))
      .map((id) => MediaAsset(id: id, createdAt: DateTime(2026)))
      .toList(growable: false);
  @override
  Future<List<String>> deleteMedia(List<String> ids) async {
    deleteCalls++;
    if (fail) throw StateError('Unavailable');
    return deleteResult ?? ids;
  }

  @override
  Future<void> manageLimited() async {}
  @override
  Future<void> openSettings() async {}
}

void main() {
  late FakeGallery repo;
  late ProviderContainer container;
  late GalleryController controller;
  setUp(() {
    repo = FakeGallery();
    container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    controller = container.read(galleryProvider.notifier);
  });
  tearDown(() => container.dispose());
  for (final permission in [
    GalleryAccess.denied,
    GalleryAccess.restricted,
    GalleryAccess.notDetermined,
    GalleryAccess.unsupported,
  ]) {
    test('$permission never queries photos', () async {
      repo.permission = permission;
      await controller.refresh();
      expect(repo.reads, 0);
      expect(container.read(galleryProvider).access, permission);
      expect(repo.requests, 0);
    });
  }
  test(
    'limited access loads selected photos and requests only explicitly',
    () async {
      repo.permission = GalleryAccess.limited;
      await controller.refresh(request: true);
      expect(repo.requests, 1);
      expect(container.read(galleryProvider).photos.single.id, 'one');
    },
  );
  test('revocation clears previously visible photos', () async {
    await controller.refresh();
    repo.permission = GalleryAccess.denied;
    await controller.refresh();
    expect(container.read(galleryProvider).photos, isEmpty);
    expect(repo.reads, 1);
  });
  test('failed page can be retried', () async {
    repo.fail = true;
    await controller.refresh();
    expect(container.read(galleryProvider).failed, isTrue);
    repo.fail = false;
    await controller.refresh();
    expect(container.read(galleryProvider).failed, isFalse);
    expect(container.read(galleryProvider).photos, hasLength(1));
  });
  test('pagination deduplicates and stops at last page', () async {
    repo.fetch = (offset) async => offset == 0
        ? List.generate(
            60,
            (i) => MediaAsset(id: '$i', createdAt: DateTime(2026)),
          )
        : [
            MediaAsset(id: '59', createdAt: DateTime(2026)),
            MediaAsset(id: '60', createdAt: DateTime(2026)),
          ];
    await controller.refresh();
    expect(container.read(galleryProvider).hasMore, isTrue);
    await controller.loadMore();
    expect(container.read(galleryProvider).photos, hasLength(61));
    expect(container.read(galleryProvider).hasMore, isFalse);
    await controller.loadMore();
    expect(repo.reads, 2);
  });
  test('pagination keeps existing photos visible while loading', () async {
    final nextPage = Completer<List<MediaAsset>>();
    repo.fetch = (offset) async => offset == 0
        ? List.generate(
            GalleryController.pageSize,
            (i) => MediaAsset(id: '$i', createdAt: DateTime(2026)),
          )
        : nextPage.future;
    await controller.refresh();

    final loading = controller.loadMore();
    await Future<void>.delayed(Duration.zero);

    final pending = container.read(galleryProvider);
    expect(pending.busy, isFalse);
    expect(pending.loadingMore, isTrue);
    expect(pending.photos, hasLength(GalleryController.pageSize));

    nextPage.complete([]);
    await loading;
    expect(container.read(galleryProvider).loadingMore, isFalse);
  });
  test(
    'changing sort reloads the first page with the selected order',
    () async {
      await controller.refresh();

      await controller.selectSort(GallerySort.oldest);

      expect(repo.requestedSorts, [GallerySort.newest, GallerySort.oldest]);
      expect(container.read(galleryProvider).sort, GallerySort.oldest);
      expect(repo.reads, 2);
    },
  );
  test('largest sorting uses size then newest date and puts unknown last', () {
    final sorted = sortMediaLargestFirst([
      MediaAsset(id: 'unknown', createdAt: DateTime(2026, 1, 5)),
      MediaAsset(id: 'small', createdAt: DateTime(2026, 1, 4), sizeBytes: 5),
      MediaAsset(
        id: 'large-old',
        createdAt: DateTime(2026, 1, 1),
        sizeBytes: 10,
      ),
      MediaAsset(
        id: 'large-new',
        createdAt: DateTime(2026, 1, 2),
        sizeBytes: 10,
      ),
    ]);

    expect(sorted.map((photo) => photo.id), [
      'large-new',
      'large-old',
      'small',
      'unknown',
    ]);
  });
  test(
    'old request cannot restore photos after permission revocation',
    () async {
      final pending = Completer<List<MediaAsset>>();
      repo.fetch = (_) => pending.future;
      final old = controller.refresh();
      await Future<void>.delayed(Duration.zero);
      repo.permission = GalleryAccess.denied;
      await controller.refresh();
      pending.complete([MediaAsset(id: 'stale', createdAt: DateTime(2026))]);
      await old;
      expect(container.read(galleryProvider).access, GalleryAccess.denied);
      expect(container.read(galleryProvider).photos, isEmpty);
    },
  );
  test(
    'permission revoked before pagination does not query next page',
    () async {
      repo.fetch = (_) async => List.generate(
        60,
        (i) => MediaAsset(id: '$i', createdAt: DateTime(2026)),
      );
      await controller.refresh();
      repo.permission = GalleryAccess.denied;
      await controller.loadMore();
      expect(repo.reads, 1);
      expect(container.read(galleryProvider).photos, isEmpty);
    },
  );
  test('offset pagination does not skip media after deletions', () async {
    final library = List.generate(
      150,
      (index) => MediaAsset(id: '$index', createdAt: DateTime(2026)),
    );
    repo.fetch = (offset) async => library
        .skip(offset)
        .take(GalleryController.pageSize)
        .toList(growable: false);
    await controller.refresh();
    expect(container.read(galleryProvider).photos, hasLength(60));

    final deleted = library.take(12).map((photo) => photo.id).toList();
    library.removeWhere((photo) => deleted.contains(photo.id));
    controller.removeDeleted(deleted);

    for (
      var loads = 0;
      loads < 10 && container.read(galleryProvider).hasMore;
      loads++
    ) {
      await controller.loadMore();
    }

    final loaded = container
        .read(galleryProvider)
        .photos
        .map((photo) => photo.id)
        .toSet();
    expect(loaded, hasLength(library.length));
    for (final photo in library) {
      expect(loaded, contains(photo.id));
    }
  });

  test('openSettings failure preserves photos', () async {
    final throwingRepo = _ThrowingGallery()
      ..fetch = (offset) async => List.generate(
        60,
        (i) => MediaAsset(id: '$i', createdAt: DateTime(2026)),
      );
    final throwingContainer = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(throwingRepo)],
    );
    addTearDown(throwingContainer.dispose);
    final throwingController = throwingContainer.read(galleryProvider.notifier);
    await throwingController.refresh();
    final beforePhotos = throwingContainer.read(galleryProvider).photos;
    await throwingController.openSettings();
    expect(throwingContainer.read(galleryProvider).photos, beforePhotos);
  });

  test('openSettings failure preserves totalMediaCount', () async {
    final throwingRepo = _ThrowingGallery();
    final throwingContainer = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(throwingRepo)],
    );
    addTearDown(throwingContainer.dispose);
    final throwingController = throwingContainer.read(galleryProvider.notifier);
    await throwingController.refresh();
    final beforeCount = throwingContainer.read(galleryProvider).totalMediaCount;
    await throwingController.openSettings();
    expect(
      throwingContainer.read(galleryProvider).totalMediaCount,
      beforeCount,
    );
  });

  test('openSettings failure preserves hasMore', () async {
    final throwingRepo = _ThrowingGallery()
      ..fetch = (offset) async => List.generate(
        60,
        (i) => MediaAsset(id: '$i', createdAt: DateTime(2026)),
      );
    final throwingContainer = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(throwingRepo)],
    );
    addTearDown(throwingContainer.dispose);
    final throwingController = throwingContainer.read(galleryProvider.notifier);
    await throwingController.refresh();
    final beforeHasMore = throwingContainer.read(galleryProvider).hasMore;
    await throwingController.openSettings();
    expect(throwingContainer.read(galleryProvider).hasMore, beforeHasMore);
  });

  test('openSettings failure preserves sort', () async {
    final throwingRepo = _ThrowingGallery();
    final throwingContainer = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(throwingRepo)],
    );
    addTearDown(throwingContainer.dispose);
    final throwingController = throwingContainer.read(galleryProvider.notifier);
    await throwingController.selectSort(GallerySort.oldest);
    await throwingController.openSettings();
    expect(throwingContainer.read(galleryProvider).sort, GallerySort.oldest);
  });

  test(
    'manageLimited invalidates galleryAlbumsProvider even when access/count unchanged',
    () async {
      final repo = FakeGallery()
        ..permission = GalleryAccess.limited
        ..fakeMediaCount = 1
        ..fakeAlbums = [
          GalleryAlbum(
            id: 'a1',
            name: 'A',
            mediaCount: 1,
            coverMedia: MediaAsset(id: 'one', createdAt: DateTime(2026)),
          ),
        ];
      final container = ProviderContainer(
        overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      final controller = container.read(galleryProvider.notifier);
      await controller.refresh();
      await container.read(galleryAlbumsProvider.future);
      final callsBefore = repo.albumCalls;
      await controller.manageLimited();
      await container.read(galleryAlbumsProvider.future);
      expect(repo.albumCalls, greaterThan(callsBefore));
    },
  );

  test('selectSort clears failed and busy while preserving data', () async {
    final repo = _ManageLimitedThrowingGallery()
      ..permission = GalleryAccess.limited;
    final container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    final controller = container.read(galleryProvider.notifier);
    await controller.refresh();
    await controller.manageLimited();
    final beforePhotos = container.read(galleryProvider).photos;
    final beforeCount = container.read(galleryProvider).totalMediaCount;
    await controller.selectSort(GallerySort.oldest);
    final state = container.read(galleryProvider);
    expect(state.failed, isFalse);
    expect(state.busy, isFalse);
    expect(state.sort, GallerySort.oldest);
    expect(state.totalMediaCount, beforeCount);
    expect(
      state.photos.map((photo) => photo.id).toList(),
      beforePhotos.map((photo) => photo.id).toList(),
    );
  });

  test('refreshIfChanged does nothing when access and count match', () async {
    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    final controller = container.read(galleryProvider.notifier);
    await controller.refresh();
    final beforeState = container.read(galleryProvider);
    final readsBefore = repo.reads;
    await controller.refreshIfChanged();
    expect(repo.reads, readsBefore);
    expect(container.read(galleryProvider), beforeState);
  });

  test('refreshIfChanged refreshes when media count changes', () async {
    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    final controller = container.read(galleryProvider.notifier);
    await controller.refresh();
    final readsBefore = repo.reads;
    repo.fakeMediaCount = 2;
    await controller.refreshIfChanged();
    expect(repo.reads, greaterThan(readsBefore));
  });

  test('refreshIfChanged refreshes when access changes', () async {
    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    final controller = container.read(galleryProvider.notifier);
    await controller.refresh();
    final readsBefore = repo.reads;
    repo.permission = GalleryAccess.limited;
    await controller.refreshIfChanged();
    expect(repo.reads, greaterThan(readsBefore));
  });

  test(
    'refresh with same access does not invalidate thumbnailProvider',
    () async {
      final repo = FakeGallery();
      final container = ProviderContainer(
        overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      final controller = container.read(galleryProvider.notifier);
      await controller.refresh();
      final beforeCalls = repo.thumbnailCalls;
      // watch a thumbnail so invalidation would rebuild it
      final subscription = container.listen(
        thumbnailProvider('one'),
        (_, _) {},
      );
      addTearDown(subscription.close);
      container.read(thumbnailProvider('one'));
      await Future<void>.delayed(Duration.zero);
      final callsBeforeRefresh = repo.thumbnailCalls;
      await controller.refresh();
      await Future<void>.delayed(Duration.zero);
      expect(repo.thumbnailCalls, callsBeforeRefresh);
      // ensure counter did not increase due to refresh
      expect(repo.thumbnailCalls, lessThanOrEqualTo(callsBeforeRefresh + 0));
      // reference beforeCalls to avoid unused
      expect(beforeCalls, isNotNull);
    },
  );

  test('refresh exception preserves photos and sets failed', () async {
    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    final controller = container.read(galleryProvider.notifier);
    await controller.refresh();
    final beforePhotos = container.read(galleryProvider).photos;
    repo.fail = true;
    await controller.refresh();
    final state = container.read(galleryProvider);
    expect(state.failed, isTrue);
    expect(
      state.photos.map((p) => p.id).toList(),
      beforePhotos.map((p) => p.id).toList(),
    );
  });

  test('refreshIfChanged does not throw when access fails', () async {
    final repo = _AccessThrowingGallery();
    final container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    final controller = container.read(galleryProvider.notifier);
    await controller.refresh();
    final before = container.read(galleryProvider);
    await controller.refreshIfChanged();
    expect(container.read(galleryProvider), before);
  });

  test('refreshIfChanged skips when busy', () async {
    final repo = FakeGallery();
    final completer = Completer<List<MediaAsset>>();
    repo.fetch = (offset) async => completer.future;
    final container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    final controller = container.read(galleryProvider.notifier);
    final loading = controller.refresh();
    await Future<void>.delayed(Duration.zero);
    final mediaCallsBefore = repo.mediaCountCalls;
    final readsBefore = repo.reads;
    await controller.refreshIfChanged();
    expect(repo.mediaCountCalls, mediaCallsBefore);
    expect(repo.reads, readsBefore);
    completer.complete([MediaAsset(id: 'one', createdAt: DateTime(2026))]);
    await loading;
  });

  test('refreshIfChanged skips when loadingMore', () async {
    final repo = FakeGallery()
      ..fetch = (offset) async => List.generate(
        GalleryController.pageSize,
        (i) => MediaAsset(id: '$i', createdAt: DateTime(2026)),
      );
    final container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    final controller = container.read(galleryProvider.notifier);
    await controller.refresh();
    final completer = Completer<List<MediaAsset>>();
    repo.fetch = (offset) async => completer.future;
    final loading = controller.loadMore();
    await Future<void>.delayed(Duration.zero);
    final mediaCallsBefore = repo.mediaCountCalls;
    final readsBefore = repo.reads;
    await controller.refreshIfChanged();
    expect(repo.mediaCountCalls, mediaCallsBefore);
    expect(repo.reads, readsBefore);
    completer.complete([MediaAsset(id: 'next', createdAt: DateTime(2026))]);
    await loading;
  });
}

class _AccessThrowingGallery extends FakeGallery {
  @override
  Future<GalleryAccess> access({bool request = false}) async =>
      throw StateError('boom');
}

class _ThrowingGallery extends FakeGallery {
  @override
  Future<void> openSettings() async => throw StateError('boom');
}

class _ManageLimitedThrowingGallery extends FakeGallery {
  @override
  Future<void> manageLimited() async => throw StateError('boom');
}
