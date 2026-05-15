import 'photo_category.dart';
import 'photo_learning_profile.dart';
import 'photo_quality.dart';

class PhotoAnalysisResult {
  const PhotoAnalysisResult({
    required this.category,
    required this.quality,
    required this.learningProfile,
  });

  final PhotoCategory category;
  final PhotoQuality quality;
  final PhotoLearningProfile learningProfile;
}
