import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';

import '../models/photo_category.dart';
import '../models/photo_format_group.dart';
import '../models/photo_item.dart';
import '../models/photo_library_snapshot.dart';
import '../services/ai/heuristic_category_service.dart';
import '../services/ai/i_ai_category_service.dart';
import '../services/media/device_photo_library_service.dart';
import '../services/media/photo_asset_registry.dart';
import '../services/media/photo_library_permission_service.dart';
import '../services/storage/i_storage_service.dart';
import '../services/storage/sqflite_storage_service.dart';

enum HomeTab {
  formatOrganization,
  contentOrganization,
  starOrganization,
  allPhotos,
}

extension HomeTabX on HomeTab {
  String get title {
    return switch (this) {
      HomeTab.formatOrganization => '格式整理',
      HomeTab.contentOrganization => '内容整理',
      HomeTab.starOrganization => '星级整理',
      HomeTab.allPhotos => '全部照片',
    };
  }
}

class PhotoLibraryController {
  PhotoLibraryController({
    required IStorageService storageService,
    required DevicePhotoLibraryService devicePhotoLibraryService,
    required IAICategoryService aiCategoryService,
  })  : _storageService = storageService,
        _devicePhotoLibraryService = devicePhotoLibraryService,
        _aiCategoryService = aiCategoryService;

  static const int defaultInitialScanLimit = 500;
  static const int _defaultQueryLimit = 600;
  static const int _learningSampleLimit = 240;
  static const int _classificationConcurrency = 18;

  final IStorageService _storageService;
  final DevicePhotoLibraryService _devicePhotoLibraryService;
  final IAICategoryService _aiCategoryService;

  Future<PhotoLibrarySnapshot> loadLibrary({
    bool forceRefresh = false,
  }) async {
    await _storageService.initialize();

    final scanResult = await _devicePhotoLibraryService.loadRecentPhotos(
      defaultInitialScanLimit,
    );

    if (scanResult.photos.isEmpty) {
      final cachedPhotos = await _storageService.queryPhotosByCapturedTime(
        limit: _defaultQueryLimit,
      );
      if (cachedPhotos.isNotEmpty) {
        return PhotoLibrarySnapshot(
          photos: cachedPhotos,
          source: PhotoLibraryDataSource.localCache,
          statusMessage:
              '实时扫描没有拿到新图片，继续展示本地缓存。原因：${scanResult.permissionStatus.description}',
        );
      }

      return PhotoLibrarySnapshot(
        photos: const <PhotoItem>[],
        source: PhotoLibraryDataSource.liveScan,
        statusMessage:
            '当前没有读取到系统相册数据。原因：${scanResult.permissionStatus.description}',
      );
    }

    final localIds = switch (_storageService) {
      final SqfliteStorageService storage =>
        (await storage.getAllPhotoIds()).toSet(),
      _ => <String>{},
    };

    final newPhotos = scanResult.photos
        .where((photo) => !localIds.contains(photo.id))
        .toList(growable: false);

    final historicalPhotos = await _storageService.queryPhotosByCapturedTime(
      limit: _learningSampleLimit,
    );

    if (newPhotos.isNotEmpty) {
      final analyzedPhotos = await _analyzePhotos(
        photos: newPhotos,
        historicalPhotos: historicalPhotos,
      );
      await _storageService.batchInsertPhotos(analyzedPhotos);
    }

    final latestPhotos = await _storageService.queryPhotosByCapturedTime(
      limit: _defaultQueryLimit,
    );
    final learnedCount = latestPhotos
        .where((photo) => photo.learningProfile?.source.name == 'learned')
        .length;

    return PhotoLibrarySnapshot(
      photos: latestPhotos,
      source: forceRefresh || localIds.isEmpty
          ? PhotoLibraryDataSource.liveScan
          : PhotoLibraryDataSource.localCache,
      statusMessage:
          '已扫描 ${scanResult.scannedCount} 张，新增 ${newPhotos.length} 张。样本学习 $learnedCount 张。',
    );
  }

  Future<List<PhotoItem>> _analyzePhotos({
    required List<PhotoItem> photos,
    required List<PhotoItem> historicalPhotos,
  }) async {
    final analyzedPhotos = <PhotoItem>[];
    final rollingSamples = <PhotoItem>[...historicalPhotos];

    for (
      var start = 0;
      start < photos.length;
      start += _classificationConcurrency
    ) {
      final end = (start + _classificationConcurrency < photos.length)
          ? start + _classificationConcurrency
          : photos.length;
      final batch = photos.sublist(start, end);

      final batchResult = await Future.wait(
        batch.map((photo) async {
          final featureVector = await _aiCategoryService.extractFeatureVector(
            photo,
          );
          final preparedPhoto = photo.copyWith(
            learningProfile: photo.learningProfile?.copyWith(
              featureVector: featureVector,
            ),
          );
          final result = await _aiCategoryService.analyzePhotoItem(
            preparedPhoto,
            learnedSamples: rollingSamples,
          );

          return preparedPhoto.copyWith(
            category: result.category,
            quality: result.quality,
            learningProfile: result.learningProfile,
            updatedAt: DateTime.now(),
          );
        }),
      );

      analyzedPhotos.addAll(batchResult);
      rollingSamples.addAll(batchResult);
    }

    return List<PhotoItem>.unmodifiable(analyzedPhotos);
  }

  List<PhotoItem> buildVisiblePhotos({
    required List<PhotoItem> source,
    required HomeTab tab,
  }) {
    final result = <PhotoItem>[...source];

    result.sort((left, right) {
      final primaryCompare = switch (tab) {
        HomeTab.formatOrganization =>
          _formatOrder(left).compareTo(_formatOrder(right)),
        HomeTab.contentOrganization =>
          _categoryOrder(left).compareTo(_categoryOrder(right)),
        HomeTab.starOrganization =>
          (right.quality?.starCount ?? 0).compareTo(left.quality?.starCount ?? 0),
        HomeTab.allPhotos => 0,
      };

      if (primaryCompare != 0) {
        return primaryCompare;
      }

      final secondaryCompare =
          (right.quality?.totalScore ?? 0).compareTo(left.quality?.totalScore ?? 0);
      if (secondaryCompare != 0) {
        return secondaryCompare;
      }

      return right.capturedAt.compareTo(left.capturedAt);
    });

    return List<PhotoItem>.unmodifiable(result);
  }

  int _formatOrder(PhotoItem photo) {
    return switch (photo.formatGroup) {
      PhotoFormatGroup.jpg => 0,
      PhotoFormatGroup.other => 1,
    };
  }

  int _categoryOrder(PhotoItem photo) {
    return switch (photo.category?.type) {
      PhotoCategoryType.person => 0,
      PhotoCategoryType.landscape => 1,
      PhotoCategoryType.other || null => 2,
    };
  }
}

final homeTabProvider = NotifierProvider<HomeTabNotifier, HomeTab>(
  HomeTabNotifier.new,
);

final photoAssetRegistryProvider = Provider<PhotoAssetRegistry>(
  (ref) => PhotoAssetRegistry(),
);

final photoLibraryPermissionServiceProvider =
    Provider<PhotoLibraryPermissionService>(
  (ref) => const PhotoLibraryPermissionService(),
);

final storageServiceProvider = Provider<IStorageService>(
  (ref) => SqfliteStorageService(),
);

final aiCategoryServiceProvider = Provider<IAICategoryService>(
  (ref) => const HeuristicCategoryService(),
);

final devicePhotoLibraryServiceProvider = Provider<DevicePhotoLibraryService>(
  (ref) => DevicePhotoLibraryService(
    permissionService: ref.watch(photoLibraryPermissionServiceProvider),
    assetRegistry: ref.watch(photoAssetRegistryProvider),
  ),
);

final photoLibraryControllerProvider = Provider<PhotoLibraryController>(
  (ref) => PhotoLibraryController(
    storageService: ref.watch(storageServiceProvider),
    devicePhotoLibraryService: ref.watch(devicePhotoLibraryServiceProvider),
    aiCategoryService: ref.watch(aiCategoryServiceProvider),
  ),
);

final photoLibraryRefreshVersionProvider =
    NotifierProvider<PhotoLibraryRefreshVersionNotifier, int>(
  PhotoLibraryRefreshVersionNotifier.new,
);

final photoLibraryProvider = FutureProvider<PhotoLibrarySnapshot>((ref) async {
  final refreshVersion = ref.watch(photoLibraryRefreshVersionProvider);
  final controller = ref.watch(photoLibraryControllerProvider);
  return controller.loadLibrary(forceRefresh: refreshVersion > 0);
});

final visiblePhotoListProvider =
    Provider<AsyncValue<PhotoLibrarySnapshot>>((ref) {
  final currentTab = ref.watch(homeTabProvider);
  final controller = ref.watch(photoLibraryControllerProvider);
  final photoSnapshotAsync = ref.watch(photoLibraryProvider);

  return photoSnapshotAsync.whenData(
    (snapshot) => snapshot.copyWith(
      photos: controller.buildVisiblePhotos(
        source: snapshot.photos,
        tab: currentTab,
      ),
    ),
  );
});

final photoAssetEntityProvider = FutureProvider.family<AssetEntity?, String>(
  (ref, assetEntityId) async {
    final registry = ref.watch(photoAssetRegistryProvider);
    return registry.resolve(assetEntityId);
  },
);

class HomeTabNotifier extends Notifier<HomeTab> {
  @override
  HomeTab build() => HomeTab.formatOrganization;

  void selectTab(int index) {
    if (index < 0 || index >= HomeTab.values.length) {
      return;
    }
    state = HomeTab.values[index];
  }
}

class PhotoLibraryRefreshVersionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void refreshNow() {
    state++;
  }
}
