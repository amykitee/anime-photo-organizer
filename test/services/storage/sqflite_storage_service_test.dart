import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:smart_album_offline/models/photo_category.dart';
import 'package:smart_album_offline/models/photo_format_group.dart';
import 'package:smart_album_offline/models/photo_item.dart';
import 'package:smart_album_offline/models/photo_learning_profile.dart';
import 'package:smart_album_offline/models/photo_quality.dart';
import 'package:smart_album_offline/services/storage/sqflite_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SqfliteStorageService', () {
    late SqfliteStorageService storageService;

    setUp(() async {
      sqfliteFfiInit();
      storageService = SqfliteStorageService(
        databaseFactory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
      await storageService.initialize();
    });

    test('can insert, query, update and clear organized photos', () async {
      final firstPhoto = PhotoItem(
        id: 'photo_1',
        fileName: 'mori_trip.jpg',
        assetEntityId: 'asset_1',
        absolutePath: '/mock/path/photo_1.jpg',
        thumbnailPath: '/mock/path/thumb_1.jpg',
        capturedAt: DateTime(2026, 4, 20, 10, 0),
        width: 4032,
        height: 3024,
        fileSizeInBytes: 2400000,
        formatGroup: PhotoFormatGroup.jpg,
        category: const PhotoCategory(
          id: 'cat_landscape',
          name: '风景',
          type: PhotoCategoryType.landscape,
        ),
        learningProfile: const PhotoLearningProfile(
          featureVector: <double>[0.5, 1, 0.8],
          source: PhotoLearningSource.learned,
          learnedSampleCount: 8,
          confidence: 0.82,
        ),
        quality: PhotoQuality.create(
          sharpnessScore: 88,
          exposureScore: 80,
          compositionScore: 84,
          textureFidelityScore: 86,
          scoredAt: DateTime(2026, 4, 20, 10, 2),
        ),
        createdAt: DateTime(2026, 4, 20, 10, 5),
        updatedAt: DateTime(2026, 4, 20, 10, 5),
      );

      final secondPhoto = PhotoItem(
        id: 'photo_2',
        fileName: 'hero_pose.png',
        assetEntityId: 'asset_2',
        absolutePath: '/mock/path/photo_2.png',
        thumbnailPath: '/mock/path/thumb_2.png',
        capturedAt: DateTime(2026, 4, 18, 8, 0),
        width: 3024,
        height: 4032,
        fileSizeInBytes: 1800000,
        formatGroup: PhotoFormatGroup.other,
        learningProfile: const PhotoLearningProfile(
          featureVector: <double>[0.3, 0, 0.7],
          source: PhotoLearningSource.heuristic,
          confidence: 0.58,
        ),
        createdAt: DateTime(2026, 4, 18, 8, 5),
        updatedAt: DateTime(2026, 4, 18, 8, 5),
      );

      await storageService.batchInsertPhotos(<PhotoItem>[
        firstPhoto,
        secondPhoto,
      ]);

      final latestPhotos = await storageService.queryPhotosByCapturedTime(
        limit: 10,
      );
      expect(latestPhotos.length, 2);
      expect(latestPhotos.first.id, 'photo_1');
      expect(latestPhotos.last.id, 'photo_2');
      expect(latestPhotos.first.formatGroup, PhotoFormatGroup.jpg);
      expect(
        latestPhotos.first.learningProfile?.source,
        PhotoLearningSource.learned,
      );

      await storageService.updatePhotoCategory(
        photoId: 'photo_2',
        category: const PhotoCategory(
          id: 'cat_person',
          name: '人物',
          type: PhotoCategoryType.person,
        ),
      );

      await storageService.updatePhotoQuality(
        photoId: 'photo_2',
        quality: PhotoQuality.create(
          sharpnessScore: 72,
          exposureScore: 70,
          compositionScore: 66,
          textureFidelityScore: 68,
        ),
      );

      final updatedPhoto = await storageService.getPhotoById('photo_2');
      expect(updatedPhoto, isNotNull);
      expect(updatedPhoto!.category?.type, PhotoCategoryType.person);
      expect(updatedPhoto.quality?.starCount, greaterThanOrEqualTo(1));

      final count = await storageService.countPhotos();
      expect(count, 2);

      await storageService.deletePhotoById('photo_1');
      final remainingCount = await storageService.countPhotos();
      expect(remainingCount, 1);

      await storageService.clearAllPhotos();
      final clearedCount = await storageService.countPhotos();
      expect(clearedCount, 0);
    });
  });
}
