import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:photo_manager/photo_manager.dart';
import '../domain/gallery_repository.dart';

class DeviceGalleryRepository implements GalleryRepository {
  static const int photoAlbumType =
      1; // PhotoManager marks user photo albums with albumType == 1.
  List<MediaAsset>? _largestCache;
  int? _largestCount;
  Future<List<MediaAsset>>? _largestInFlight;

  final Map<String, List<MediaAsset>> _albumSizeCaches = {};
  final Map<String, Future<List<MediaAsset>>> _albumInFlight = {};

  List<AssetPathEntity>? _albumCache;

  Future<int> Function()? mediaCountProvider;
  Future<List<String>> Function(List<String> ids)? deleteMediaImpl;
  Future<void> Function()? manageLimitedImpl;
  Future<List<MediaAsset>> Function(int count)? sizeIndexBuilder;
  Future<List<MediaAsset>> Function(String albumId)? albumSizeIndexBuilder;

  Future<List<AssetPathEntity>> Function()? albumPathsProvider;
  Future<GalleryAlbum?> Function(AssetPathEntity path)? albumLoader;

  DeviceGalleryRepository({
    this.mediaCountProvider,
    this.deleteMediaImpl,
    this.manageLimitedImpl,
    this.sizeIndexBuilder,
    this.albumSizeIndexBuilder,
    this.albumPathsProvider,
    this.albumLoader,
  });

  static const _permission = PermissionRequestOption(
    androidPermission: AndroidPermission(
      type: RequestType.common,
      mediaLocation: false,
    ),
  );

  @override
  Future<GalleryAccess> access({bool request = false}) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return GalleryAccess.unsupported;
    }
    final value = request
        ? await PhotoManager.requestPermissionExtend(requestOption: _permission)
        : await PhotoManager.getPermissionState(requestOption: _permission);
    return switch (value) {
      PermissionState.authorized => GalleryAccess.authorized,
      PermissionState.limited => GalleryAccess.limited,
      PermissionState.denied => GalleryAccess.denied,
      PermissionState.restricted => GalleryAccess.restricted,
      PermissionState.notDetermined => GalleryAccess.notDetermined,
    };
  }

  @override
  Future<int?> mediaCount() async {
    if (mediaCountProvider != null) return mediaCountProvider!();
    return PhotoManager.getAssetCount(type: RequestType.common);
  }

  @override
  Future<List<GalleryAlbum>> albums({int? limit}) async {
    final paths = albumPathsProvider != null
        ? await albumPathsProvider!()
        : await _loadAlbumPaths(
            filterOption: _filterForSort(GallerySort.newest),
          );
    final filtered = paths
        .where((path) => path.albumType == photoAlbumType && !path.isAll)
        .toList(growable: false);

    final result = <GalleryAlbum>[];
    const batchSize = 6;
    for (var i = 0; i < filtered.length; i += batchSize) {
      if (limit != null && result.length >= limit) break;
      final batch = filtered.skip(i).take(batchSize).toList(growable: false);
      final loaded = await Future.wait(
        batch.map((path) async {
          try {
            if (albumLoader != null) return await albumLoader!(path);
            final count = await path.assetCountAsync;
            if (count <= 0) return null;
            final coverAssets = await path.getAssetListPaged(
              page: 0,
              size: 1,
              type: RequestType.common,
            );
            return GalleryAlbum(
              id: path.id,
              name: path.name,
              mediaCount: count,
              coverMedia: coverAssets.isEmpty
                  ? null
                  : _toMediaAsset(coverAssets[0]),
            );
          } catch (_) {
            return null;
          }
        }),
      );
      for (final album in loaded) {
        if (album != null) result.add(album);
        if (limit != null && result.length >= limit) break;
      }
    }
    final output = limit == null ? result : result.take(limit).toList();
    return List.unmodifiable(output);
  }

  @override
  Future<GalleryAlbum?> album(String id) async {
    final path = await _albumPath(id);
    if (path == null) return null;
    try {
      final count = await path.assetCountAsync;
      final coverAssets = count == 0
          ? <AssetEntity>[]
          : await path.getAssetListPaged(
              page: 0,
              size: 1,
              type: RequestType.common,
            );
      return GalleryAlbum(
        id: path.id,
        name: path.name,
        mediaCount: count,
        coverMedia: coverAssets.isEmpty ? null : _toMediaAsset(coverAssets[0]),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<MediaAsset>> pageFrom(
    int offset,
    int size, {
    GallerySort sort = GallerySort.newest,
  }) async {
    if (sort == GallerySort.largest) {
      return _largestPage(offset, size);
    }
    final assets = await PhotoManager.getAssetListRange(
      start: offset,
      end: offset + size,
      type: RequestType.common,
      filterOption: _filterForSort(sort),
    );
    return assets.map(_toMediaAsset).toList(growable: false);
  }

  @override
  Future<List<MediaAsset>> albumPageFrom(
    String albumId,
    int offset,
    int size, {
    GallerySort sort = GallerySort.newest,
  }) async {
    if (sort == GallerySort.largest) {
      final all = await _albumSizeIndex(albumId);
      if (offset >= all.length) return const [];
      final end = (offset + size).clamp(0, all.length);
      return all.sublist(offset, end);
    }
    final path = await _albumPath(albumId, sort: sort);
    if (path == null) return const [];
    final assets = await path.getAssetListRange(
      start: offset,
      end: offset + size,
      type: RequestType.common,
    );
    return assets.map(_toMediaAsset).toList(growable: false);
  }

  Future<List<MediaAsset>> _largestPage(int offset, int size) async {
    final count = await mediaCount() ?? 0;
    final all = await _ensureLargestIndex(count);
    if (offset >= all.length) return const [];
    final end = (offset + size).clamp(0, all.length);
    return all.sublist(offset, end);
  }

  Future<List<MediaAsset>> _ensureLargestIndex(int count) {
    if (_largestCache != null && _largestCache!.length == count) {
      return Future.value(_largestCache!);
    }
    if (_largestInFlight != null && _largestCount == count) {
      return _largestInFlight!;
    }
    _largestCount = count;
    final future =
        (sizeIndexBuilder != null
                ? sizeIndexBuilder!(count)
                : _buildSizeIndex(count))
            .then((result) {
              _largestCache = result;
              _largestInFlight = null;
              return result;
            })
            .catchError((Object error) {
              _largestInFlight = null;
              _largestCount = null;
              throw error;
            });
    _largestInFlight = future;
    return future;
  }

  Future<List<MediaAsset>> _buildSizeIndex(int count) async {
    if (count == 0) return const [];
    final assets = <AssetEntity>[];
    const queryBatchSize = 500;
    for (var start = 0; start < count; start += queryBatchSize) {
      assets.addAll(
        await PhotoManager.getAssetListRange(
          start: start,
          end: (start + queryBatchSize).clamp(0, count),
          type: RequestType.common,
        ),
      );
    }
    return _sizeIndexFromAssets(assets);
  }

  Future<List<MediaAsset>> _ensureAlbumSizeIndex(String albumId) {
    final cached = _albumSizeCaches[albumId];
    if (cached != null) return Future.value(cached);
    final inFlight = _albumInFlight[albumId];
    if (inFlight != null) return inFlight;
    final future =
        (albumSizeIndexBuilder != null
                ? albumSizeIndexBuilder!(albumId)
                : _buildAlbumSizeIndex(albumId))
            .then((result) {
              _albumSizeCaches[albumId] = result;
              _albumInFlight.remove(albumId);
              return result;
            })
            .catchError((Object error) {
              _albumInFlight.remove(albumId);
              throw error;
            });
    _albumInFlight[albumId] = future;
    return future;
  }

  Future<List<MediaAsset>> _albumSizeIndex(String albumId) =>
      _ensureAlbumSizeIndex(albumId);

  Future<List<MediaAsset>> _buildAlbumSizeIndex(String albumId) async {
    final path = await _albumPath(albumId);
    if (path == null) return const [];
    final count = await path.assetCountAsync;
    if (count == 0) return const [];
    final assets = <AssetEntity>[];
    const queryBatchSize = 500;
    for (var start = 0; start < count; start += queryBatchSize) {
      assets.addAll(
        await path.getAssetListRange(
          start: start,
          end: (start + queryBatchSize).clamp(0, count),
          type: RequestType.common,
        ),
      );
    }
    return _sizeIndexFromAssets(assets);
  }

  Future<List<MediaAsset>> _sizeIndexFromAssets(
    List<AssetEntity> assets,
  ) async {
    final photos = <MediaAsset>[];
    const metadataBatchSize = 12;
    for (var start = 0; start < assets.length; start += metadataBatchSize) {
      final end = (start + metadataBatchSize).clamp(0, assets.length);
      final batch = assets.sublist(start, end);
      photos.addAll(
        await Future.wait(
          batch.map((asset) async {
            int? sizeBytes;
            try {
              sizeBytes = await asset.fileSize;
            } catch (_) {
              sizeBytes = null;
            }
            return _toMediaAsset(asset, sizeBytes: sizeBytes);
          }),
        ),
      );
    }
    return sortMediaLargestFirst(photos);
  }

  @override
  Future<Uint8List?> thumbnail(String id) async {
    final asset = await AssetEntity.fromId(id);
    return asset?.thumbnailDataWithSize(const ThumbnailSize.square(256));
  }

  @override
  Future<Uint8List?> preview(String id) async {
    final asset = await AssetEntity.fromId(id);
    return asset?.thumbnailDataWithSize(const ThumbnailSize(1440, 1440));
  }

  @override
  Future<File?> mediaFile(String id) async {
    final asset = await AssetEntity.fromId(id);
    if (asset == null || asset.type != AssetType.video) return null;
    return asset.file;
  }

  @override
  Future<List<MediaAsset>> resolveMedia(Iterable<String> ids) async {
    final orderedIds = ids.toList(growable: false);
    final photos = <MediaAsset>[];
    const batchSize = 12;
    for (var start = 0; start < orderedIds.length; start += batchSize) {
      final end = (start + batchSize).clamp(0, orderedIds.length);
      final resolved = await Future.wait(
        orderedIds.sublist(start, end).map((id) async {
          final asset = await AssetEntity.fromId(id);
          return asset == null ? null : _toMediaAsset(asset);
        }),
      );
      photos.addAll(resolved.nonNulls);
    }
    return List.unmodifiable(photos);
  }

  @override
  Future<List<String>> deleteMedia(List<String> ids) async {
    final deleted = await (deleteMediaImpl != null
        ? deleteMediaImpl!(ids)
        : PhotoManager.editor.deleteWithIds(List.unmodifiable(ids)));
    _largestCache = null;
    _largestCount = null;
    _largestInFlight = null;
    _albumSizeCaches.clear();
    _albumInFlight.clear();
    _albumCache = null;
    return deleted;
  }

  @override
  Future<void> manageLimited() async {
    if (manageLimitedImpl != null) {
      await manageLimitedImpl!();
    } else {
      await PhotoManager.presentLimited(type: RequestType.common);
    }
    _largestCache = null;
    _largestCount = null;
    _largestInFlight = null;
    _albumSizeCaches.clear();
    _albumInFlight.clear();
    _albumCache = null;
  }

  @override
  Future<void> openSettings() => PhotoManager.openSetting();

  Future<AssetPathEntity?> _albumPath(
    String id, {
    GallerySort sort = GallerySort.newest,
  }) async {
    final cached = (_albumCache ?? await _loadAlbumPaths())
        .where((path) => path.id == id)
        .firstOrNull;
    if (cached == null) return null;
    return AssetPathEntity.fromId(
      cached.id,
      filterOption: _filterForSort(sort),
      type: RequestType.common,
      albumType: cached.albumType,
    );
  }

  Future<List<AssetPathEntity>> _loadAlbumPaths({
    FilterOptionGroup? filterOption,
  }) async {
    final paths = await PhotoManager.getAssetPathList(
      hasAll: false,
      onlyAll: false,
      type: RequestType.common,
      filterOption: filterOption ?? _filterForSort(GallerySort.newest),
    );
    _albumCache = paths
        .where((path) => path.albumType == photoAlbumType && !path.isAll)
        .toList(growable: false);
    return _albumCache!;
  }

  FilterOptionGroup _filterForSort(GallerySort sort) => FilterOptionGroup(
    orders: [
      OrderOption(
        type: OrderOptionType.createDate,
        asc: sort == GallerySort.oldest,
      ),
    ],
  );

  MediaAsset _toMediaAsset(AssetEntity asset, {int? sizeBytes}) => MediaAsset(
    id: asset.id,
    createdAt: asset.createDateTime,
    sizeBytes: sizeBytes,
    mediaType: asset.type == AssetType.video
        ? MediaType.video
        : MediaType.image,
    duration: asset.type == AssetType.video
        ? Duration(seconds: asset.duration)
        : null,
  );
}
