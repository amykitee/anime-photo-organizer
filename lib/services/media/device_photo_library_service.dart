import 'dart:math' as math;

import 'package:path/path.dart' as p;
import 'package:photo_manager/photo_manager.dart';

import '../../models/photo_format_group.dart';
import '../../models/photo_item.dart';
import '../../models/photo_learning_profile.dart';
import 'photo_asset_registry.dart';
import 'photo_library_permission_service.dart';

class DevicePhotoScanResult {
  const DevicePhotoScanResult({
    required this.photos,
    required this.permissionStatus,
    required this.scannedCount,
  });

  final List<PhotoItem> photos;
  final PhotoLibraryPermissionStatus permissionStatus;
  final int scannedCount;
}

class DevicePhotoLibraryService {
  DevicePhotoLibraryService({
    required this.permissionService,
    required this.assetRegistry,
  });

  static const int defaultPageSize = 100;
  static const int defaultConcurrentTasks = 12;

  final PhotoLibraryPermissionService permissionService;
  final PhotoAssetRegistry assetRegistry;

  Future<DevicePhotoScanResult> loadRecentPhotos(
    int limit, {
    int pageSize = defaultPageSize,
    int concurrentTasks = defaultConcurrentTasks,
    bool resolveAbsolutePath = false,
  }) async {
    final permissionStatus = await permissionService.requestPermission();
    if (!permissionStatus.canReadAssets) {
      return DevicePhotoScanResult(
        photos: const <PhotoItem>[],
        permissionStatus: permissionStatus,
        scannedCount: 0,
      );
    }

    final recentAssets = await _fetchRecentImageAssets(
      limit: limit,
      pageSize: pageSize,
    );
    assetRegistry.cacheAssets(recentAssets);

    final now = DateTime.now();
    final photos = await _mapWithConcurrencyLimit<AssetEntity, PhotoItem>(
      items: recentAssets,
      concurrency: concurrentTasks,
      mapper: (asset) => _convertAssetToPhotoItem(
        asset,
        resolveAbsolutePath: resolveAbsolutePath,
        now: now,
      ),
    );

    return DevicePhotoScanResult(
      photos: List<PhotoItem>.unmodifiable(photos),
      permissionStatus: permissionStatus,
      scannedCount: photos.length,
    );
  }

  Future<List<AssetEntity>> _fetchRecentImageAssets({
    required int limit,
    required int pageSize,
  }) async {
    final filterOption = FilterOptionGroup(
      imageOption: const FilterOption(
        needTitle: true,
        sizeConstraint: SizeConstraint(ignoreSize: true),
      ),
      orders: const <OrderOption>[
        OrderOption(type: OrderOptionType.createDate, asc: false),
      ],
    );

    final pathList = await PhotoManager.getAssetPathList(
      onlyAll: true,
      type: RequestType.image,
      filterOption: filterOption,
    );

    if (pathList.isEmpty) {
      return const <AssetEntity>[];
    }

    final allPhotosPath = pathList.first;
    final totalAssetCount = await allPhotosPath.assetCountAsync;
    final targetCount = math.min(limit, totalAssetCount);
    final result = <AssetEntity>[];

    for (var page = 0; result.length < targetCount; page++) {
      final pageAssets = await allPhotosPath.getAssetListPaged(
        page: page,
        size: pageSize,
      );

      if (pageAssets.isEmpty) {
        break;
      }

      for (final asset in pageAssets) {
        if (asset.type == AssetType.image) {
          result.add(asset);
        }
        if (result.length >= targetCount) {
          break;
        }
      }
    }

    return result;
  }

  Future<PhotoItem> _convertAssetToPhotoItem(
    AssetEntity asset, {
    required bool resolveAbsolutePath,
    required DateTime now,
  }) async {
    var absolutePath = '';
    var fileSizeInBytes = 0;

    if (resolveAbsolutePath) {
      final file = await asset.file;
      if (file != null) {
        absolutePath = file.path;
        fileSizeInBytes = await file.length();
      }
    }

    final title = await PhotoManager.plugin.getTitleAsync(asset) ?? asset.id;
    final formatGroup = _inferFormatGroup(
      fileName: title,
      absolutePath: absolutePath,
    );

    return PhotoItem(
      id: asset.id,
      fileName: title,
      assetEntityId: asset.id,
      absolutePath: absolutePath,
      thumbnailPath: null,
      capturedAt: asset.createDateTime,
      width: asset.width,
      height: asset.height,
      fileSizeInBytes: fileSizeInBytes,
      formatGroup: formatGroup,
      learningProfile: const PhotoLearningProfile(
        featureVector: <double>[],
        source: PhotoLearningSource.heuristic,
      ),
      createdAt: now,
      updatedAt: now,
    );
  }

  PhotoFormatGroup _inferFormatGroup({
    required String fileName,
    required String absolutePath,
  }) {
    final extension = p
        .extension(fileName.isNotEmpty ? fileName : absolutePath)
        .toLowerCase();

    if (extension == '.jpg' || extension == '.jpeg') {
      return PhotoFormatGroup.jpg;
    }

    return PhotoFormatGroup.other;
  }

  Future<List<R>> _mapWithConcurrencyLimit<T, R>({
    required List<T> items,
    required int concurrency,
    required Future<R> Function(T item) mapper,
  }) async {
    if (items.isEmpty) {
      return <R>[];
    }

    final safeConcurrency = concurrency <= 0 ? 1 : concurrency;
    final result = <R>[];

    for (var start = 0; start < items.length; start += safeConcurrency) {
      final end = math.min(start + safeConcurrency, items.length);
      final chunk = items.sublist(start, end);
      final chunkResult = await Future.wait(chunk.map(mapper));
      result.addAll(chunkResult);
    }

    return result;
  }
}
