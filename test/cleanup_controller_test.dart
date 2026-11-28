import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:swipepix/features/cleanup/application/cleanup_controller.dart';
import 'package:swipepix/features/gallery/application/gallery_controller.dart';
import 'package:swipepix/features/gallery/domain/gallery_repository.dart';
import 'package:swipepix/core/data/local_store.dart';

import 'gallery_controller_test.dart' show FakeGallery;

class _SlowRestoreGallery extends FakeGallery {
  final Completer<void> gate = Completer<void>();

  @override
  Future<List<MediaAsset>> resolveMedia(Iterable<String> ids) async {
    await gate.future;
    return super.resolveMedia(ids);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeGallery repository;
  late ProviderContainer container;
  late CleanupController controller;
  final photos = [
    MediaAsset(id: 'one', createdAt: DateTime(2026, 1, 1)),
    MediaAsset(id: 'two', createdAt: DateTime(2026, 1, 2)),
    MediaAsset(id: 'three', createdAt: DateTime(2026, 1, 3)),
  ];

  setUp(() {
    repository = FakeGallery();
    container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repository)],
    );
    controller = container.read(cleanupProvider.notifier);
    controller.start(photos);
  });

  tearDown(() => container.dispose());

  test('mark and keep advance without deleting', () {
    controller.markForDeletion();
    controller.keep();

    final state = container.read(cleanupProvider);
    expect(state.index, 2);
    expect(state.pendingDeletion, {'one'});
    expect(repository.deleteCalls, 0);
  });

  test('undo restores the previous card and pending selection', () {
    controller.markForDeletion();
    controller.undo();

    final state = container.read(cleanupProvider);
    expect(state.current?.id, 'one');
    expect(state.pendingDeletion, isEmpty);
    expect(state.history, isEmpty);
  });

  test('unmark keeps a photo out of deletion request', () async {
    controller.markForDeletion();
    controller.markForDeletion();
    controller.unmark('one');

    final result = await controller.deletePending();

    expect(result.deleted, ['two']);
    expect(repository.deleteCalls, 1);
    expect(container.read(cleanupProvider).pendingDeletion, isEmpty);
  });

  test('partial deletion preserves photos that were not deleted', () async {
    repository.deleteResult = ['one'];
    controller.markForDeletion();
    controller.markForDeletion();

    final result = await controller.deletePending();

    expect(result.deleted, ['one']);
    expect(result.remaining, ['two']);
    expect(container.read(cleanupProvider).pendingDeletion, {'two'});
    expect(container.read(cleanupProvider).deleteFailed, isTrue);
  });

  test(
    'deleting during a session preserves the next unreviewed photo',
    () async {
      controller.markForDeletion();

      await controller.deletePending();

      final state = container.read(cleanupProvider);
      expect(state.current?.id, 'two');
      expect(state.index, 0);
      expect(state.photos.map((photo) => photo.id), ['two', 'three']);
    },
  );

  test('revoked access blocks deletion and preserves selection', () async {
    repository.permission = GalleryAccess.denied;
    controller.markForDeletion();

    final result = await controller.deletePending();

    expect(repository.deleteCalls, 0);
    expect(result.remaining, ['one']);
    expect(container.read(cleanupProvider).pendingDeletion, {'one'});
  });

  test('plugin failure preserves all selected photos', () async {
    repository.fail = true;
    controller.markForDeletion();

    final result = await controller.deletePending();

    expect(result.deleted, isEmpty);
    expect(result.remaining, ['one']);
    expect(container.read(cleanupProvider).pendingDeletion, {'one'});
  });

  test('next batch loads new photos without repeating reviewed ones', () async {
    repository.fetch = (offset) async => offset == 0
        ? List.generate(
            GalleryController.pageSize,
            (index) => MediaAsset(id: '$index', createdAt: DateTime(2026)),
          )
        : [
            MediaAsset(id: '59', createdAt: DateTime(2026)),
            MediaAsset(id: '60', createdAt: DateTime(2026)),
          ];
    await container.read(galleryProvider.notifier).refresh();
    controller.start(container.read(galleryProvider).photos);
    for (var index = 0; index < GalleryController.pageSize; index++) {
      controller.keep();
    }

    final added = await controller.loadNextBatch();
    final state = container.read(cleanupProvider);

    expect(added, NextBatchResult.loaded);
    expect(repository.reads, 2);
    expect(state.current?.id, '60');
    expect(state.photos.map((photo) => photo.id).toSet(), hasLength(61));
    expect(state.loadingNextBatch, isFalse);
  });

  test('next batch first uses already loaded unseen photos', () async {
    repository.fetch = (_) async => [
      MediaAsset(id: 'one', createdAt: DateTime(2026)),
      MediaAsset(id: 'two', createdAt: DateTime(2026)),
    ];
    await container.read(galleryProvider.notifier).refresh();
    controller.start([MediaAsset(id: 'one', createdAt: DateTime(2026))]);
    controller.keep();

    final added = await controller.loadNextBatch();

    expect(added, NextBatchResult.loaded);
    expect(repository.reads, 1);
    expect(container.read(cleanupProvider).current?.id, 'two');
  });

  test('session survives a new provider container', () async {
    final store = MemoryLocalStore();
    final first = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(repository),
      ],
    );
    final firstController = first.read(cleanupProvider.notifier);
    firstController.start(photos);
    firstController.markForDeletion();
    await firstController.flushPersistence();
    first.dispose();

    final second = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(second.dispose);
    final restored = second.read(cleanupProvider);

    expect(restored.index, 1);
    expect(restored.current?.id, 'two');
    expect(restored.pendingDeletion, {'one'});
  });

  test('restore discards inaccessible photos and adjusts progress', () async {
    final store = MemoryLocalStore();
    final first = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(repository),
      ],
    );
    final firstController = first.read(cleanupProvider.notifier);
    firstController.start(photos);
    firstController.markForDeletion();
    firstController.keep();
    await firstController.flushPersistence();
    first.dispose();
    repository.unavailableIds.add('one');

    final second = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(second.dispose);
    final didRestore = await second.read(cleanupProvider.notifier).restore();
    final restored = second.read(cleanupProvider);

    expect(didRestore, isTrue);
    expect(restored.photos.map((photo) => photo.id), ['two', 'three']);
    expect(restored.index, 1);
    expect(restored.current?.id, 'three');
    expect(restored.pendingDeletion, isEmpty);
  });

  test('corrupted saved session is ignored safely', () async {
    final store = MemoryLocalStore();
    await store.setString(LocalStoreKeys.cleanupSession, '{not valid json');
    final restoredContainer = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(restoredContainer.dispose);

    expect(restoredContainer.read(cleanupProvider).hasSession, isFalse);
  });

  test(
    'negative saved index is clamped instead of dropping the session',
    () async {
      final store = MemoryLocalStore();
      await store.setString(
        LocalStoreKeys.cleanupSession,
        jsonEncode({
          'version': 1,
          'index': -3,
          'media': [
            {
              'id': 'one',
              'createdAt': DateTime(2026, 1, 1).millisecondsSinceEpoch,
            },
            {
              'id': 'two',
              'createdAt': DateTime(2026, 1, 2).millisecondsSinceEpoch,
            },
          ],
          'pending': <String>[],
          'history': [
            {'mediaId': 'one', 'decision': 'keep'},
          ],
          'source': {'type': 'library', 'sort': 'newest'},
        }),
      );
      final restoredContainer = ProviderContainer(
        overrides: [
          localStoreProvider.overrideWithValue(store),
          galleryRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(restoredContainer.dispose);

      final restored = restoredContainer.read(cleanupProvider);
      expect(restored.hasSession, isTrue);
      expect(restored.index, 0);
      expect(restored.current?.id, 'one');
      expect(restored.history, isEmpty);
    },
  );

  test('deleting media refreshes album metadata', () async {
    final store = MemoryLocalStore();
    repository.fakeAlbums = [
      GalleryAlbum(id: 'album', name: 'Album', mediaCount: 2),
    ];
    final albumContainer = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(albumContainer.dispose);
    final subscription = albumContainer.listen(
      galleryAlbumsProvider,
      (_, _) {},
    );
    addTearDown(subscription.close);

    final initial = await albumContainer.read(galleryAlbumsProvider.future);
    expect(initial.single.mediaCount, 2);

    final albumController = albumContainer.read(cleanupProvider.notifier);
    albumController.start(photos.take(2));
    albumController.markForDeletion();
    albumController.markForDeletion();

    repository.fakeAlbums = [
      GalleryAlbum(id: 'album', name: 'Album', mediaCount: 0),
    ];
    await albumController.deletePending();
    await albumContainer.read(galleryAlbumsProvider.future);

    final refreshed = albumContainer.read(galleryAlbumsProvider).requireValue;
    expect(refreshed.single.mediaCount, 0);
  });

  test('swipes are ignored while a restore is running', () async {
    final store = MemoryLocalStore();
    await store.setString(
      LocalStoreKeys.cleanupSession,
      jsonEncode({
        'version': 1,
        'index': 1,
        'media': [
          {
            'id': 'one',
            'createdAt': DateTime(2026, 1, 1).millisecondsSinceEpoch,
          },
          {
            'id': 'two',
            'createdAt': DateTime(2026, 1, 2).millisecondsSinceEpoch,
          },
        ],
        'pending': ['one'],
        'history': [
          {'mediaId': 'one', 'decision': 'keep'},
        ],
        'source': {'type': 'library', 'sort': 'newest'},
      }),
    );
    final slowRepository = _SlowRestoreGallery();
    final restoreContainer = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(slowRepository),
      ],
    );
    addTearDown(restoreContainer.dispose);
    final restoreController = restoreContainer.read(cleanupProvider.notifier);

    final restoring = restoreController.restore();
    await Future<void>.delayed(Duration.zero);
    final before = restoreContainer.read(cleanupProvider);
    expect(before.restoring, isTrue);

    restoreController.keep();
    restoreController.undo();
    restoreController.unmark('one');

    final during = restoreContainer.read(cleanupProvider);
    expect(during.index, before.index);
    expect(during.history, before.history);
    expect(during.pendingDeletion, before.pendingDeletion);

    slowRepository.gate.complete();
    await restoring;
  });

  test('restore denial preserves photos', () async {
    final deniedRepo = FakeGallery()..permission = GalleryAccess.denied;
    final deniedContainer = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(deniedRepo)],
    );
    addTearDown(deniedContainer.dispose);
    final deniedController = deniedContainer.read(cleanupProvider.notifier);
    deniedController.start(photos);
    deniedController.keep();
    deniedController.markForDeletion();
    final before = deniedContainer.read(cleanupProvider);
    await deniedController.restore();
    expect(deniedContainer.read(cleanupProvider).photos, before.photos);
  });

  test('restore denial preserves index', () async {
    final deniedRepo = FakeGallery()..permission = GalleryAccess.denied;
    final deniedContainer = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(deniedRepo)],
    );
    addTearDown(deniedContainer.dispose);
    final deniedController = deniedContainer.read(cleanupProvider.notifier);
    deniedController.start(photos);
    deniedController.keep();
    deniedController.markForDeletion();
    final before = deniedContainer.read(cleanupProvider);
    await deniedController.restore();
    expect(deniedContainer.read(cleanupProvider).index, before.index);
  });

  test('restore denial preserves pendingDeletion', () async {
    final deniedRepo = FakeGallery()..permission = GalleryAccess.denied;
    final deniedContainer = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(deniedRepo)],
    );
    addTearDown(deniedContainer.dispose);
    final deniedController = deniedContainer.read(cleanupProvider.notifier);
    deniedController.start(photos);
    deniedController.keep();
    deniedController.markForDeletion();
    final before = deniedContainer.read(cleanupProvider);
    await deniedController.restore();
    expect(
      deniedContainer.read(cleanupProvider).pendingDeletion,
      before.pendingDeletion,
    );
  });

  test('restore denial preserves history', () async {
    final deniedRepo = FakeGallery()..permission = GalleryAccess.denied;
    final deniedContainer = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(deniedRepo)],
    );
    addTearDown(deniedContainer.dispose);
    final deniedController = deniedContainer.read(cleanupProvider.notifier);
    deniedController.start(photos);
    deniedController.keep();
    deniedController.markForDeletion();
    final before = deniedContainer.read(cleanupProvider);
    await deniedController.restore();
    expect(deniedContainer.read(cleanupProvider).history, before.history);
  });

  test('restore denial preserves source', () async {
    final deniedRepo = FakeGallery()..permission = GalleryAccess.denied;
    final deniedContainer = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(deniedRepo)],
    );
    addTearDown(deniedContainer.dispose);
    final deniedController = deniedContainer.read(cleanupProvider.notifier);
    deniedController.start(photos);
    deniedController.keep();
    deniedController.markForDeletion();
    final before = deniedContainer.read(cleanupProvider);
    await deniedController.restore();
    expect(deniedContainer.read(cleanupProvider).source, before.source);
  });
  // appended tests
  test('deletePending success resets deleting and deleteFailed', () async {
    repository = FakeGallery();
    container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repository)],
    );
    controller = container.read(cleanupProvider.notifier);
    controller.start(photos);
    controller.markForDeletion();
    final result = await controller.deletePending();
    final state = container.read(cleanupProvider);
    expect(state.deleting, isFalse);
    expect(state.deleteFailed, isFalse);
    expect(result.deleted, isNotEmpty);
  });

  test('deletePending partial sets deleteFailed true', () async {
    repository = FakeGallery()..deleteResult = ['one'];
    container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repository)],
    );
    controller = container.read(cleanupProvider.notifier);
    controller.start(photos);
    controller.markForDeletion();
    controller.keep();
    controller.markForDeletion();
    await controller.deletePending();
    final state = container.read(cleanupProvider);
    expect(state.deleting, isFalse);
    expect(state.deleteFailed, isTrue);
  });

  test('deletePending failure resets deleting', () async {
    repository = FakeGallery()..fail = true;
    container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repository)],
    );
    controller = container.read(cleanupProvider.notifier);
    controller.start(photos);
    controller.markForDeletion();
    await controller.deletePending();
    final state = container.read(cleanupProvider);
    expect(state.deleting, isFalse);
  });

  test('restore success resets restoring and restoreFailed', () async {
    repository = FakeGallery();
    container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repository)],
    );
    controller = container.read(cleanupProvider.notifier);
    controller.start(photos);
    controller.keep();
    controller.markForDeletion();
    final ok = await controller.restore();
    final state = container.read(cleanupProvider);
    expect(ok, isTrue);
    expect(state.restoring, isFalse);
    expect(state.restoreFailed, isFalse);
  });

  test('restore failure sets restoreFailed true', () async {
    repository = FakeGallery()..permission = GalleryAccess.denied;
    container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repository)],
    );
    controller = container.read(cleanupProvider.notifier);
    controller.start(photos);
    controller.keep();
    controller.markForDeletion();
    final ok = await controller.restore();
    final state = container.read(cleanupProvider);
    expect(ok, isFalse);
    expect(state.restoring, isFalse);
    expect(state.restoreFailed, isTrue);
  });

  test('loadNextBatch with photos resets loadingNextBatch', () async {
    repository = FakeGallery()
      ..fetch = (offset) async => [
        MediaAsset(id: 'four', createdAt: DateTime(2026, 1, 4)),
      ];
    container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repository)],
    );
    controller = container.read(cleanupProvider.notifier);
    controller.start(photos);
    controller.keep();
    controller.keep();
    controller.keep();
    await controller.loadNextBatch();
    final state = container.read(cleanupProvider);
    expect(state.loadingNextBatch, isFalse);
  });

  test('loadNextBatch empty resets loadingNextBatch', () async {
    repository = FakeGallery();
    container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repository)],
    );
    controller = container.read(cleanupProvider.notifier);
    controller.start(photos);
    controller.keep();
    controller.keep();
    controller.keep();
    await controller.loadNextBatch();
    final state = container.read(cleanupProvider);
    expect(state.loadingNextBatch, isFalse);
  });

  test('loadNextBatch exception resets loadingNextBatch', () async {
    repository = FakeGallery()..fail = true;
    container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repository)],
    );
    controller = container.read(cleanupProvider.notifier);
    controller.start(
      photos,
      source: const CleanupSource.album(albumId: 'a', albumName: 'A'),
    );
    controller.keep();
    controller.keep();
    controller.keep();
    await controller.loadNextBatch();
    final state = container.read(cleanupProvider);
    expect(state.loadingNextBatch, isFalse);
  });

  test('100 decisions write media key only once', () async {
    final store = _CountingLocalStore();
    final container = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final controller = container.read(cleanupProvider.notifier);
    controller.start(photos);
    await controller.flushPersistence();
    final mediaWritesAfterStart = store.mediaWrites;
    for (var i = 0; i < 100; i++) {
      if (container.read(cleanupProvider).current != null) {
        controller.keep();
      }
    }
    await controller.flushPersistence();
    expect(store.mediaWrites, mediaWritesAfterStart);
    expect(store.mediaWrites, 1);
  });

  test('session round trips after flush and recreate', () async {
    final store = MemoryLocalStore();
    final container = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    final controller = container.read(cleanupProvider.notifier);
    controller.start(photos);
    controller.keep();
    controller.markForDeletion();
    await controller.flushPersistence();
    container.dispose();

    final container2 = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container2.dispose);
    final restored = container2.read(cleanupProvider);
    expect(restored.photos, hasLength(3));
    expect(restored.index, 2);
    expect(restored.pendingDeletion, contains('two'));
  });

  test('migrates from legacy v1 json', () async {
    final store = MemoryLocalStore();
    final legacy = jsonEncode({
      'version': 1,
      'index': 1,
      'media': [
        {'id': 'one', 'createdAt': DateTime(2026, 1, 1).millisecondsSinceEpoch},
      ],
      'pending': <String>[],
      'source': {'type': 'library', 'sort': 'newest'},
      'history': <Map<String, dynamic>>[],
    });
    await store.setString(LocalStoreKeys.cleanupSession, legacy);
    final container = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final state = container.read(cleanupProvider);
    expect(state.photos.map((p) => p.id), contains('one'));
    expect(state.index, 1);
  });

  test('interrupted migration with new and old keys keeps new data', () async {
    final store = MemoryLocalStore();
    final mediaPayload = jsonEncode([
      {'id': 'new', 'createdAt': DateTime(2026, 1, 1).millisecondsSinceEpoch},
    ]);
    final progressPayload = jsonEncode({
      'version': 1,
      'index': 0,
      'pending': <String>[],
      'source': {'type': 'library', 'sort': 'newest'},
      'history': <Map<String, dynamic>>[],
    });
    await store.setString(LocalStoreKeys.cleanupSessionMedia, mediaPayload);
    await store.setString(
      LocalStoreKeys.cleanupSessionProgress,
      progressPayload,
    );
    await store.setString(LocalStoreKeys.cleanupSession, '{"version":1}');
    final container = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final state = container.read(cleanupProvider);
    expect(state.photos.map((p) => p.id), contains('new'));
  });

  test('corrupt progress key returns empty state', () async {
    final store = MemoryLocalStore();
    final mediaPayload = jsonEncode([
      {'id': 'one', 'createdAt': DateTime(2026, 1, 1).millisecondsSinceEpoch},
    ]);
    await store.setString(LocalStoreKeys.cleanupSessionMedia, mediaPayload);
    await store.setString(LocalStoreKeys.cleanupSessionProgress, '{not json');
    final container = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final state = container.read(cleanupProvider);
    expect(state.photos, isEmpty);
  });

  test('LocalStoreKeys.all contains new cleanup keys', () {
    expect(
      LocalStoreKeys.all,
      containsAll([
        LocalStoreKeys.cleanupSessionMedia,
        LocalStoreKeys.cleanupSessionProgress,
      ]),
    );
  });

  test('migration keeps v1 when progress write fails', () async {
    final store = _ThrowingProgressStore();
    final legacy = jsonEncode({
      'version': 1,
      'index': 1,
      'media': [
        {'id': 'one', 'createdAt': DateTime(2026, 1, 1).millisecondsSinceEpoch},
      ],
      'pending': <String>[],
      'source': {'type': 'library', 'sort': 'newest'},
      'history': <Map<String, dynamic>>[],
    });
    await store.setString(LocalStoreKeys.cleanupSession, legacy);
    final container = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    final controller = container.read(cleanupProvider.notifier);
    await controller.flushPersistence();
    expect(store.getString(LocalStoreKeys.cleanupSession), isNotNull);
    final state = container.read(cleanupProvider);
    expect(state.photos.map((p) => p.id), contains('one'));
    container.dispose();

    final container2 = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container2.dispose);
    final state2 = container2.read(cleanupProvider);
    expect(state2.photos.map((p) => p.id), contains('one'));
  });

  test('migration removes v1 after successful flush', () async {
    final store = MemoryLocalStore();
    final legacy = jsonEncode({
      'version': 1,
      'index': 0,
      'media': [
        {'id': 'one', 'createdAt': DateTime(2026, 1, 1).millisecondsSinceEpoch},
      ],
      'pending': <String>[],
      'source': {'type': 'library', 'sort': 'newest'},
      'history': <Map<String, dynamic>>[],
    });
    await store.setString(LocalStoreKeys.cleanupSession, legacy);
    final container = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    final controller = container.read(cleanupProvider.notifier);
    await controller.flushPersistence();
    expect(store.getString(LocalStoreKeys.cleanupSession), isNull);
    container.dispose();
  });

  test('deletePending persists media list for recreation', () async {
    final store = MemoryLocalStore();
    final container = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(FakeGallery()),
      ],
    );
    final controller = container.read(cleanupProvider.notifier);
    final letters = ['A', 'B', 'C', 'D', 'E'];
    final media = [
      for (final id in letters)
        MediaAsset(id: id, createdAt: DateTime(2026, 1, 1)),
    ];
    controller.start(media);
    controller.markForDeletion();
    controller.markForDeletion();
    controller.keep();
    expect(container.read(cleanupProvider).pendingDeletion, {'A', 'B'});
    expect(container.read(cleanupProvider).index, 3);

    await controller.deletePending();
    await controller.flushPersistence();
    container.dispose();

    final container2 = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container2.dispose);
    final restored = container2.read(cleanupProvider);
    expect(restored.photos.map((p) => p.id).toList(), ['C', 'D', 'E']);
    expect(restored.index, 1);
    expect(restored.current?.id, 'D');
  });

  test('deletePending persisted media survives restore', () async {
    final store = MemoryLocalStore();
    final container = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(FakeGallery()),
      ],
    );
    final controller = container.read(cleanupProvider.notifier);
    final letters = ['A', 'B', 'C', 'D', 'E'];
    final media = [
      for (final id in letters)
        MediaAsset(id: id, createdAt: DateTime(2026, 1, 1)),
    ];
    controller.start(media);
    controller.markForDeletion();
    controller.markForDeletion();
    controller.keep();
    await controller.deletePending();
    await controller.flushPersistence();
    container.dispose();

    final repo = FakeGallery();
    final container2 = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container2.dispose);
    final controller2 = container2.read(cleanupProvider.notifier);
    final ok = await controller2.restore();
    expect(ok, isTrue);
    expect(controller2.state.current?.id, 'D');
  });

  test('round trips with coherent mediaLength', () async {
    final store = MemoryLocalStore();
    final container = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    final controller = container.read(cleanupProvider.notifier);
    controller.start(photos);
    controller.keep();
    await controller.flushPersistence();
    container.dispose();

    final progressRaw = store.getString(LocalStoreKeys.cleanupSessionProgress)!;
    final progress = jsonDecode(progressRaw) as Map<String, dynamic>;
    expect(progress['mediaLength'], 3);

    final container2 = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container2.dispose);
    final restored = container2.read(cleanupProvider);
    expect(restored.photos, hasLength(3));
    expect(restored.index, 1);
  });

  test('inconsistent mediaLength returns empty and clears keys', () async {
    final store = MemoryLocalStore();
    final mediaPayload = jsonEncode([
      {'id': 'one', 'createdAt': DateTime(2026, 1, 1).millisecondsSinceEpoch},
    ]);
    final progressPayload = jsonEncode({
      'version': 1,
      'index': 0,
      'pending': <String>[],
      'source': {'type': 'library', 'sort': 'newest'},
      'history': <Map<String, dynamic>>[],
      'mediaLength': 2,
    });
    await store.setString(LocalStoreKeys.cleanupSessionMedia, mediaPayload);
    await store.setString(
      LocalStoreKeys.cleanupSessionProgress,
      progressPayload,
    );

    final container = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    final state = container.read(cleanupProvider);
    expect(state.photos, isEmpty);
    final controller = container.read(cleanupProvider.notifier);
    await controller.flushPersistence();
    expect(store.getString(LocalStoreKeys.cleanupSessionMedia), isNull);
    expect(store.getString(LocalStoreKeys.cleanupSessionProgress), isNull);
    container.dispose();
  });

  test('progress without mediaLength still loads', () async {
    final store = MemoryLocalStore();
    final mediaPayload = jsonEncode([
      {'id': 'one', 'createdAt': DateTime(2026, 1, 1).millisecondsSinceEpoch},
    ]);
    final progressPayload = jsonEncode({
      'version': 1,
      'index': 0,
      'pending': <String>[],
      'source': {'type': 'library', 'sort': 'newest'},
      'history': <Map<String, dynamic>>[],
    });
    await store.setString(LocalStoreKeys.cleanupSessionMedia, mediaPayload);
    await store.setString(
      LocalStoreKeys.cleanupSessionProgress,
      progressPayload,
    );

    final container = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final state = container.read(cleanupProvider);
    expect(state.photos.map((p) => p.id), contains('one'));
  });

  test('after deletePending mediaLength matches photos', () async {
    final store = MemoryLocalStore();
    final container = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(FakeGallery()),
      ],
    );
    final controller = container.read(cleanupProvider.notifier);
    final media = [
      for (final id in ['A', 'B', 'C', 'D', 'E'])
        MediaAsset(id: id, createdAt: DateTime(2026, 1, 1)),
    ];
    controller.start(media);
    controller.markForDeletion();
    controller.markForDeletion();
    controller.keep();
    await controller.deletePending();
    await controller.flushPersistence();

    final progressRaw = store.getString(LocalStoreKeys.cleanupSessionProgress)!;
    final progress = jsonDecode(progressRaw) as Map<String, dynamic>;
    final mediaRaw = store.getString(LocalStoreKeys.cleanupSessionMedia)!;
    final mediaList = jsonDecode(mediaRaw) as List;
    expect(progress['mediaLength'], mediaList.length);
    expect(progress['mediaLength'], 3);
    container.dispose();
  });

  test('loadNextBatch persists consistent media and progress', () async {
    final store = MemoryLocalStore();
    final repo = FakeGallery()
      ..fetch = (offset) async => [
        MediaAsset(id: 'D', createdAt: DateTime(2026, 1, 4)),
        MediaAsset(id: 'E', createdAt: DateTime(2026, 1, 5)),
      ];
    final container = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(repo),
      ],
    );
    final controller = container.read(cleanupProvider.notifier);
    final media = [
      for (final id in ['A', 'B', 'C'])
        MediaAsset(id: id, createdAt: DateTime(2026, 1, 1)),
    ];
    controller.start(media);
    controller.markForDeletion();
    controller.keep();
    controller.keep();
    expect(container.read(cleanupProvider).isComplete, isTrue);
    expect(container.read(cleanupProvider).pendingDeletion, {'A'});

    await container.read(galleryProvider.notifier).refresh();
    final result = await controller.loadNextBatch();
    expect(result, NextBatchResult.loaded);
    await controller.flushPersistence();
    container.dispose();

    final container2 = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container2.dispose);
    final restored = container2.read(cleanupProvider);
    expect(restored.photos.map((p) => p.id).toList(), [
      'A',
      'B',
      'C',
      'D',
      'E',
    ]);
    expect(restored.pendingDeletion, {'A'});
  });

  test('debounce progress writes', () async {
    final store = _CountingLocalStore();
    final manyPhotos = [
      for (var i = 0; i < 101; i++)
        MediaAsset(id: 'p$i', createdAt: DateTime(2026, 1, 1)),
    ];
    final container = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    final controller = container.read(cleanupProvider.notifier);
    controller.start(manyPhotos);
    await controller.flushPersistence();
    final baseline = store.progressWrites;
    for (var i = 0; i < 100; i++) {
      controller.keep();
    }
    await Future<void>.delayed(Duration.zero);
    expect(store.progressWrites, baseline);
    await Future.delayed(const Duration(milliseconds: 450));
    await controller.flushPersistence();
    expect(store.progressWrites, baseline + 1);
    final progressRaw = store.getString(LocalStoreKeys.cleanupSessionProgress);
    expect(progressRaw, isNotNull);
    final progress = jsonDecode(progressRaw!) as Map<String, dynamic>;
    expect(progress['index'], 100);
    container.dispose();
  });

  test('flushPersistence writes progress immediately', () async {
    final store = _CountingLocalStore();
    final container = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final controller = container.read(cleanupProvider.notifier);
    controller.start(photos);
    await controller.flushPersistence();
    final baseline = store.progressWrites;
    controller.keep();
    await controller.flushPersistence();
    expect(store.progressWrites, baseline + 1);
    final progressRaw = store.getString(LocalStoreKeys.cleanupSessionProgress)!;
    expect((jsonDecode(progressRaw) as Map<String, dynamic>)['index'], 1);
  });

  test('lifecycle paused flushes progress', () async {
    final store = _CountingLocalStore();
    final container = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final controller = container.read(cleanupProvider.notifier);
    controller.start(photos);
    await controller.flushPersistence();
    final baseline = store.progressWrites;
    controller.keep();
    controller.didChangeAppLifecycleState(AppLifecycleState.paused);
    await controller.flushPersistence();
    expect(store.progressWrites, baseline + 1);
  });

  test('discardSession cancels pending progress write', () async {
    final store = _CountingLocalStore();
    final container = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    final controller = container.read(cleanupProvider.notifier);
    controller.start(photos);
    await controller.flushPersistence();
    controller.keep();
    controller.discardSession();
    await controller.flushPersistence();
    await Future.delayed(const Duration(milliseconds: 450));
    await controller.flushPersistence();
    expect(store.getString(LocalStoreKeys.cleanupSessionMedia), isNull);
    expect(store.getString(LocalStoreKeys.cleanupSessionProgress), isNull);
    container.dispose();
  });

  test('dispose flushes progress', () async {
    final store = _CountingLocalStore();
    final container = ProviderContainer(
      overrides: [localStoreProvider.overrideWithValue(store)],
    );
    final controller = container.read(cleanupProvider.notifier);
    controller.start(photos);
    await controller.flushPersistence();
    controller.keep();
    container.dispose();
    await Future.delayed(Duration.zero);
    final progressRaw = store.getString(LocalStoreKeys.cleanupSessionProgress);
    expect(progressRaw, isNotNull);
    expect((jsonDecode(progressRaw!) as Map<String, dynamic>)['index'], 1);
  });

  test('loadNextBatch recreate without waiting timer', () async {
    final store = MemoryLocalStore();
    final repo = FakeGallery()
      ..fetch = (offset) async => [
        MediaAsset(id: 'D', createdAt: DateTime(2026, 1, 4)),
      ];
    final container = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(repo),
      ],
    );
    final controller = container.read(cleanupProvider.notifier);
    final media = [
      for (final id in ['A', 'B', 'C'])
        MediaAsset(id: id, createdAt: DateTime(2026, 1, 1)),
    ];
    controller.start(media);
    controller.keep();
    controller.keep();
    controller.keep();
    await container.read(galleryProvider.notifier).refresh();
    await controller.loadNextBatch();
    await controller.flushPersistence();
    container.dispose();

    final container2 = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container2.dispose);
    final restored = container2.read(cleanupProvider);
    expect(restored.photos.map((p) => p.id).toList(), ['A', 'B', 'C', 'D']);
  });

  test('deletePending flushes pending swipe', () async {
    final store = MemoryLocalStore();
    final container = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(FakeGallery()),
      ],
    );
    final controller = container.read(cleanupProvider.notifier);
    final media = [
      for (final id in ['A', 'B', 'C'])
        MediaAsset(id: id, createdAt: DateTime(2026, 1, 1)),
    ];
    controller.start(media);
    controller.keep();
    controller.markForDeletion();
    await controller.deletePending();
    await controller.flushPersistence();
    container.dispose();

    final container2 = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(FakeGallery()),
      ],
    );
    addTearDown(container2.dispose);
    final restored = container2.read(cleanupProvider);
    expect(restored.index, 1);
    expect(restored.current?.id, 'C');
  });

  test('loadNextBatch returns loaded when photos added', () async {
    final repo = FakeGallery()
      ..fetch = (offset) async => [
        MediaAsset(id: 'four', createdAt: DateTime(2026, 1, 4)),
      ];
    final container = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(MemoryLocalStore()),
        galleryRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(cleanupProvider.notifier);
    controller.start([
      MediaAsset(id: 'one', createdAt: DateTime(2026, 1, 1)),
      MediaAsset(id: 'two', createdAt: DateTime(2026, 1, 2)),
      MediaAsset(id: 'three', createdAt: DateTime(2026, 1, 3)),
    ]);
    controller.keep();
    controller.keep();
    controller.keep();
    await container.read(galleryProvider.notifier).refresh();
    final result = await controller.loadNextBatch();
    expect(result, NextBatchResult.loaded);
  });

  test('loadNextBatch returns exhausted when empty', () async {
    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(MemoryLocalStore()),
        galleryRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(cleanupProvider.notifier);
    controller.start([
      MediaAsset(id: 'one', createdAt: DateTime(2026, 1, 1)),
      MediaAsset(id: 'two', createdAt: DateTime(2026, 1, 2)),
      MediaAsset(id: 'three', createdAt: DateTime(2026, 1, 3)),
    ]);
    controller.keep();
    controller.keep();
    controller.keep();
    final result = await controller.loadNextBatch();
    expect(result, NextBatchResult.exhausted);
  });

  test('loadNextBatch returns failed on exception', () async {
    final repo = FakeGallery()..fail = true;
    final container = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(MemoryLocalStore()),
        galleryRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(cleanupProvider.notifier);
    controller.start([
      MediaAsset(id: 'one', createdAt: DateTime(2026, 1, 1)),
      MediaAsset(id: 'two', createdAt: DateTime(2026, 1, 2)),
      MediaAsset(id: 'three', createdAt: DateTime(2026, 1, 3)),
    ], source: const CleanupSource.album(albumId: 'a', albumName: 'A'));
    controller.keep();
    controller.keep();
    controller.keep();
    final result = await controller.loadNextBatch();
    expect(result, NextBatchResult.failed);
  });

  test(
    'restore that discards missing photos persists atomically before recreate',
    () async {
      final store = MemoryLocalStore();
      final repo = FakeGallery()
        ..fetch = (_) async => [
          MediaAsset(id: '1', createdAt: DateTime(2026, 1, 1)),
          MediaAsset(id: '2', createdAt: DateTime(2026, 1, 2)),
          MediaAsset(id: '3', createdAt: DateTime(2026, 1, 3)),
        ];
      final first = ProviderContainer(
        overrides: [
          localStoreProvider.overrideWithValue(store),
          galleryRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(first.dispose);
      final firstController = first.read(cleanupProvider.notifier);
      firstController.start([
        MediaAsset(id: '1', createdAt: DateTime(2026, 1, 1)),
        MediaAsset(id: '2', createdAt: DateTime(2026, 1, 2)),
        MediaAsset(id: '3', createdAt: DateTime(2026, 1, 3)),
      ]);
      firstController.keep();
      firstController.markForDeletion();
      await firstController.flushPersistence();
      repo.unavailableIds.add('1');
      await firstController.restore();
      await firstController.flushPersistence();

      final second = ProviderContainer(
        overrides: [
          localStoreProvider.overrideWithValue(store),
          galleryRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(second.dispose);
      final restored = second.read(cleanupProvider);
      expect(restored.hasSession, isTrue);
      expect(restored.photos.map((p) => p.id), ['2', '3']);
      expect(restored.pendingDeletion, {'2'});
    },
  );

  test('swipe then discardSession then paused does not write keys', () async {
    final store = _CountingLocalStore();
    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(cleanupProvider.notifier);
    controller.start([
      MediaAsset(id: '1', createdAt: DateTime(2026, 1, 1)),
      MediaAsset(id: '2', createdAt: DateTime(2026, 1, 2)),
    ]);
    await controller.flushPersistence();
    final mediaBefore = store.mediaWrites;
    final progressBefore = store.progressWrites;

    controller.keep();
    controller.discardSession();
    controller.didChangeAppLifecycleState(AppLifecycleState.paused);
    await controller.flushPersistence();

    expect(store.getString(LocalStoreKeys.cleanupSessionMedia), isNull);
    expect(store.getString(LocalStoreKeys.cleanupSessionProgress), isNull);
    expect(store.mediaWrites, mediaBefore);
    expect(store.progressWrites, progressBefore);
  });

  test(
    'flushPersistence on restored session without changes does not modify keys',
    () async {
      final store = MemoryLocalStore();
      final repo = FakeGallery();
      final first = ProviderContainer(
        overrides: [
          localStoreProvider.overrideWithValue(store),
          galleryRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(first.dispose);
      final firstController = first.read(cleanupProvider.notifier);
      firstController.start([
        MediaAsset(id: '1', createdAt: DateTime(2026, 1, 1)),
        MediaAsset(id: '2', createdAt: DateTime(2026, 1, 2)),
      ]);
      await firstController.flushPersistence();
      final mediaBefore = store.getString(LocalStoreKeys.cleanupSessionMedia);
      final progressBefore = store.getString(
        LocalStoreKeys.cleanupSessionProgress,
      );

      final second = ProviderContainer(
        overrides: [
          localStoreProvider.overrideWithValue(store),
          galleryRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(second.dispose);
      final secondController = second.read(cleanupProvider.notifier);
      await secondController.flushPersistence();

      expect(store.getString(LocalStoreKeys.cleanupSessionMedia), mediaBefore);
      expect(
        store.getString(LocalStoreKeys.cleanupSessionProgress),
        progressBefore,
      );
    },
  );

  test('flushPersistence with no pending progress does not write', () async {
    final store = _CountingLocalStore();
    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(cleanupProvider.notifier);
    controller.start([
      MediaAsset(id: '1', createdAt: DateTime(2026, 1, 1)),
      MediaAsset(id: '2', createdAt: DateTime(2026, 1, 2)),
    ]);
    await controller.flushPersistence();
    final mediaBefore = store.mediaWrites;
    final progressBefore = store.progressWrites;

    await controller.flushPersistence();

    expect(store.mediaWrites, mediaBefore);
    expect(store.progressWrites, progressBefore);
  });
}

class _CountingLocalStore implements LocalStore {
  final MemoryLocalStore _inner = MemoryLocalStore();
  int mediaWrites = 0;
  int progressWrites = 0;

  @override
  bool? getBool(String key) => _inner.getBool(key);

  @override
  String? getString(String key) => _inner.getString(key);

  @override
  Future<void> setBool(String key, bool value) => _inner.setBool(key, value);

  @override
  Future<void> setString(String key, String value) async {
    if (key == LocalStoreKeys.cleanupSessionMedia) mediaWrites++;
    if (key == LocalStoreKeys.cleanupSessionProgress) progressWrites++;
    await _inner.setString(key, value);
  }

  @override
  Future<void> remove(String key) => _inner.remove(key);
}

class _ThrowingProgressStore extends MemoryLocalStore {
  @override
  Future<void> setString(String key, String value) async {
    if (key == LocalStoreKeys.cleanupSessionProgress) {
      throw StateError('boom');
    }
    await super.setString(key, value);
  }
}
