import '../../models/photo_analysis_result.dart';
import '../../models/photo_item.dart';

abstract interface class IAICategoryService {
  Future<List<double>> extractFeatureVector(PhotoItem photo);

  Future<PhotoAnalysisResult> analyzePhotoItem(
    PhotoItem photo, {
    List<PhotoItem> learnedSamples = const <PhotoItem>[],
  });
}
