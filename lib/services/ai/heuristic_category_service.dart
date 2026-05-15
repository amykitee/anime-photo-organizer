import 'dart:math' as math;

import '../../models/photo_analysis_result.dart';
import '../../models/photo_category.dart';
import '../../models/photo_format_group.dart';
import '../../models/photo_item.dart';
import '../../models/photo_learning_profile.dart';
import '../../models/photo_quality.dart';
import 'i_ai_category_service.dart';

class HeuristicCategoryService implements IAICategoryService {
  const HeuristicCategoryService();

  static const PhotoCategory _personCategory = PhotoCategory(
    id: 'cat_person',
    name: '人物',
    type: PhotoCategoryType.person,
  );

  static const PhotoCategory _landscapeCategory = PhotoCategory(
    id: 'cat_landscape',
    name: '风景',
    type: PhotoCategoryType.landscape,
  );

  static const PhotoCategory _otherCategory = PhotoCategory(
    id: 'cat_other',
    name: '其他',
    type: PhotoCategoryType.other,
  );

  static const List<String> _personKeywords = <String>[
    'selfie',
    'portrait',
    'person',
    'avatar',
    'people',
    'me',
    '自拍',
    '人像',
    '人物',
  ];

  static const List<String> _landscapeKeywords = <String>[
    'landscape',
    'travel',
    'mountain',
    'beach',
    'sea',
    'sky',
    'park',
    'sunset',
    '风景',
    '旅行',
    '海边',
    '天空',
    '公园',
    '山',
  ];

  static const List<String> _lowQualityKeywords = <String>[
    'blur',
    'draft',
    'temp',
    'test',
    '截图',
    'screenshot',
  ];

  @override
  Future<List<double>> extractFeatureVector(PhotoItem photo) async {
    final normalizedName = photo.fileName.trim().toLowerCase();
    final aspectRatio = photo.aspectRatio;
    final megaPixels = (photo.width * photo.height) / 1000000;
    final squareBias = 1 - (aspectRatio - 1).abs().clamp(0, 1);

    return <double>[
      (aspectRatio.clamp(0.3, 3.0) / 3.0).toDouble(),
      photo.isLandscape ? 1 : 0,
      (megaPixels / 16).clamp(0, 1).toDouble(),
      photo.formatGroup == PhotoFormatGroup.jpg ? 1 : 0,
      _containsAnyKeyword(normalizedName, _personKeywords) ? 1 : 0,
      _containsAnyKeyword(normalizedName, _landscapeKeywords) ? 1 : 0,
      squareBias.toDouble(),
      (normalizedName.length / 40).clamp(0, 1).toDouble(),
    ];
  }

  @override
  Future<PhotoAnalysisResult> analyzePhotoItem(
    PhotoItem photo, {
    List<PhotoItem> learnedSamples = const <PhotoItem>[],
  }) async {
    final featureVector =
        photo.learningProfile?.featureVector.isNotEmpty == true
        ? photo.learningProfile!.featureVector
        : await extractFeatureVector(photo);
    final heuristicCategory = _classifyWithHeuristic(photo, featureVector);
    final heuristicQuality = _scoreWithHeuristic(photo, featureVector);

    final learnedResult = _learnFromSamples(
      featureVector: featureVector,
      learnedSamples: learnedSamples,
    );

    if (learnedResult != null) {
      return PhotoAnalysisResult(
        category: learnedResult.category ?? heuristicCategory,
        quality: learnedResult.quality ?? heuristicQuality,
        learningProfile: PhotoLearningProfile(
          featureVector: featureVector,
          source: PhotoLearningSource.learned,
          learnedSampleCount: learnedResult.sampleCount,
          confidence: learnedResult.confidence,
        ),
      );
    }

    return PhotoAnalysisResult(
      category: heuristicCategory,
      quality: heuristicQuality,
      learningProfile: PhotoLearningProfile(
        featureVector: featureVector,
        source: PhotoLearningSource.heuristic,
        learnedSampleCount: 0,
        confidence: 0.58,
      ),
    );
  }

  PhotoCategory _classifyWithHeuristic(PhotoItem photo, List<double> vector) {
    final personKeywordScore = vector[4];
    final landscapeKeywordScore = vector[5];
    final squareBias = vector[6];

    if (personKeywordScore > 0.5 ||
        (!photo.isLandscape && squareBias > 0.62 && photo.aspectRatio < 1.05)) {
      return _personCategory;
    }

    if (landscapeKeywordScore > 0.5 ||
        (photo.isLandscape && photo.aspectRatio >= 1.18)) {
      return _landscapeCategory;
    }

    return _otherCategory;
  }

  PhotoQuality _scoreWithHeuristic(PhotoItem photo, List<double> vector) {
    final megaPixels = (photo.width * photo.height) / 1000000;
    final preferredAspectBonus = _preferredAspectBonus(photo.aspectRatio);
    final formatBonus = photo.formatGroup == PhotoFormatGroup.jpg ? 6 : 3;
    final keywordPenalty =
        _containsAnyKeyword(photo.fileName.toLowerCase(), _lowQualityKeywords)
        ? 18
        : 0;

    final sharpnessScore = _clampScore(
      (42 + megaPixels * 7 + formatBonus - keywordPenalty).round(),
    );
    final exposureScore = _clampScore(
      (58 + preferredAspectBonus * 0.45 - keywordPenalty * 0.6).round(),
    );
    final compositionScore = _clampScore(
      (54 + preferredAspectBonus + vector[5] * 6 + vector[4] * 4).round(),
    );
    final textureFidelityScore = _clampScore(
      (46 + megaPixels * 5 + formatBonus - keywordPenalty * 0.7).round(),
    );

    return PhotoQuality.create(
      sharpnessScore: sharpnessScore,
      exposureScore: exposureScore,
      compositionScore: compositionScore,
      textureFidelityScore: textureFidelityScore,
      scoredAt: photo.capturedAt.add(const Duration(seconds: 30)),
    );
  }

  _LearnedAnalysisResult? _learnFromSamples({
    required List<double> featureVector,
    required List<PhotoItem> learnedSamples,
  }) {
    final validSamples = learnedSamples
        .where(
          (sample) =>
              sample.category != null &&
              sample.quality != null &&
              sample.learningProfile?.featureVector.isNotEmpty == true,
        )
        .toList(growable: false);

    if (validSamples.length < 6) {
      return null;
    }

    final neighbors =
        validSamples
            .map(
              (sample) => _Neighbor(
                photo: sample,
                distance: _euclideanDistance(
                  featureVector,
                  sample.learningProfile!.featureVector,
                ),
              ),
            )
            .where((neighbor) => neighbor.distance <= 0.9)
            .toList()
          ..sort((left, right) => left.distance.compareTo(right.distance));

    if (neighbors.length < 4) {
      return null;
    }

    final topNeighbors = neighbors
        .take(math.min(6, neighbors.length))
        .toList(growable: false);
    final nearestDistance = topNeighbors.first.distance;

    if (nearestDistance > 0.38) {
      return null;
    }

    final totalWeight = topNeighbors.fold<double>(
      0,
      (sum, neighbor) => sum + neighbor.weight,
    );
    final weightByType = <PhotoCategoryType, double>{};
    var sharpness = 0.0;
    var exposure = 0.0;
    var composition = 0.0;
    var texture = 0.0;

    for (final neighbor in topNeighbors) {
      final category = neighbor.photo.category!;
      final quality = neighbor.photo.quality!;
      weightByType[category.type] =
          (weightByType[category.type] ?? 0) + neighbor.weight;
      sharpness += quality.sharpnessScore * neighbor.weight;
      exposure += quality.exposureScore * neighbor.weight;
      composition += quality.compositionScore * neighbor.weight;
      texture += quality.textureFidelityScore * neighbor.weight;
    }

    final bestEntry = weightByType.entries.reduce(
      (left, right) => left.value >= right.value ? left : right,
    );
    final confidence = (bestEntry.value / totalWeight).clamp(0.55, 0.96);

    return _LearnedAnalysisResult(
      category: _categoryFromType(bestEntry.key),
      quality: PhotoQuality.create(
        sharpnessScore: (sharpness / totalWeight).round(),
        exposureScore: (exposure / totalWeight).round(),
        compositionScore: (composition / totalWeight).round(),
        textureFidelityScore: (texture / totalWeight).round(),
      ),
      confidence: confidence,
      sampleCount: topNeighbors.length,
    );
  }

  PhotoCategory _categoryFromType(PhotoCategoryType type) {
    return switch (type) {
      PhotoCategoryType.person => _personCategory,
      PhotoCategoryType.landscape => _landscapeCategory,
      PhotoCategoryType.other => _otherCategory,
    };
  }

  double _preferredAspectBonus(double aspectRatio) {
    const preferredRatios = <double>[1.0, 4 / 3, 3 / 2, 16 / 9, 9 / 16];
    final minDistance = preferredRatios
        .map((ratio) => (ratio - aspectRatio).abs())
        .reduce(math.min);
    final bonus = 24 - minDistance * 30;
    return bonus.clamp(4, 24).toDouble();
  }

  bool _containsAnyKeyword(String value, List<String> keywords) {
    for (final keyword in keywords) {
      if (value.contains(keyword)) {
        return true;
      }
    }
    return false;
  }

  double _euclideanDistance(List<double> left, List<double> right) {
    final minLength = math.min(left.length, right.length);
    var sum = 0.0;

    for (var index = 0; index < minLength; index++) {
      final diff = left[index] - right[index];
      sum += diff * diff;
    }

    return math.sqrt(sum);
  }

  int _clampScore(int value) {
    if (value < 0) {
      return 0;
    }
    if (value > 100) {
      return 100;
    }
    return value;
  }
}

class _Neighbor {
  const _Neighbor({required this.photo, required this.distance});

  final PhotoItem photo;
  final double distance;

  double get weight => 1 / (distance + 0.08);
}

class _LearnedAnalysisResult {
  const _LearnedAnalysisResult({
    required this.category,
    required this.quality,
    required this.confidence,
    required this.sampleCount,
  });

  final PhotoCategory? category;
  final PhotoQuality? quality;
  final double confidence;
  final int sampleCount;
}
