import '../../models/photo_category.dart';
import '../../models/photo_item.dart';
import '../../models/photo_quality.dart';

abstract interface class IStorageService {
  Future<void> initialize();

  Future<void> batchInsertPhotos(List<PhotoItem> photos);

  Future<List<PhotoItem>> queryPhotosByCapturedTime({
    required int limit,
    DateTime? cursorCapturedAtExclusive,
    bool descending = true,
  });

  Future<PhotoItem?> getPhotoById(String photoId);

  Future<void> updatePhotoCategory({
    required String photoId,
    required PhotoCategory category,
  });

  Future<void> updatePhotoQuality({
    required String photoId,
    required PhotoQuality quality,
  });

  Future<void> deletePhotoById(String photoId);

  Future<int> countPhotos();

  Future<void> clearAllPhotos();
}
