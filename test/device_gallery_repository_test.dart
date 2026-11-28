import 'package:flutter_test/flutter_test.dart';

import 'package:swipepix/features/gallery/data/device_gallery_repository.dart';
import 'package:swipepix/features/gallery/domain/gallery_repository.dart';

void main() {
  test('simultaneous largest calls build size index once', () async {
    var builds = 0;
    final repo = DeviceGalleryRepository(
      mediaCountProvider: () async => 4,
      sizeIndexBuilder: (count) async {
        builds++;
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return List.generate(
          count,
          (i) => MediaAsset(id: '$i', createdAt: DateTime(2026)),
        );
      },
    );

    final f1 = repo.pageFrom(0, 2, sort: GallerySort.largest);
    final f2 = repo.pageFrom(0, 2, sort: GallerySort.largest);
    final results = await Future.wait([f1, f2]);

    expect(builds, 1);
    expect(results[0], hasLength(2));
    expect(results[1], hasLength(2));
  });

  test('albumPageFrom largest twice builds album index once', () async {
    var builds = 0;
    final repo = DeviceGalleryRepository(
      albumSizeIndexBuilder: (albumId) async {
        builds++;
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return List.generate(
          4,
          (i) => MediaAsset(id: '$albumId-$i', createdAt: DateTime(2026)),
        );
      },
    );

    await repo.albumPageFrom('a', 0, 2, sort: GallerySort.largest);
    await repo.albumPageFrom('a', 0, 2, sort: GallerySort.largest);

    expect(builds, 1);
  });

  test(
    'successful deleteMedia invalidates cache, failed delete does not',
    () async {
      var builds = 0;
      final repo = DeviceGalleryRepository(
        mediaCountProvider: () async => 3,
        sizeIndexBuilder: (count) async {
          builds++;
          return List.generate(
            count,
            (i) => MediaAsset(id: '$i', createdAt: DateTime(2026)),
          );
        },
        deleteMediaImpl: (ids) async => ids,
      );

      await repo.pageFrom(0, 2, sort: GallerySort.largest);
      final buildsAfterFirst = builds;
      await repo.deleteMedia(['0']);
      await repo.pageFrom(0, 2, sort: GallerySort.largest);
      expect(builds, buildsAfterFirst + 1);

      repo.deleteMediaImpl = (ids) async => throw StateError('boom');
      final buildsBeforeFailed = builds;
      try {
        await repo.deleteMedia(['1']);
      } catch (_) {}
      await repo.pageFrom(0, 2, sort: GallerySort.largest);
      expect(builds, buildsBeforeFailed);
    },
  );

  test('failed index build allows retry', () async {
    var shouldThrow = true;
    var builds = 0;
    final repo = DeviceGalleryRepository(
      mediaCountProvider: () async => 3,
      sizeIndexBuilder: (count) async {
        builds++;
        if (shouldThrow) {
          shouldThrow = false;
          throw StateError('boom');
        }
        return List.generate(
          count,
          (i) => MediaAsset(id: '$i', createdAt: DateTime(2026)),
        );
      },
    );

    try {
      await repo.pageFrom(0, 2, sort: GallerySort.largest);
    } catch (_) {}
    final page = await repo.pageFrom(0, 2, sort: GallerySort.largest);
    expect(page, hasLength(2));
    expect(builds, 2);
  });
}
