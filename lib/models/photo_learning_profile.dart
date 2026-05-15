enum PhotoLearningSource { heuristic, learned }

extension PhotoLearningSourceX on PhotoLearningSource {
  String get displayName {
    return switch (this) {
      PhotoLearningSource.heuristic => '规则识别',
      PhotoLearningSource.learned => '样本学习',
    };
  }
}

class PhotoLearningProfile {
  const PhotoLearningProfile({
    required this.featureVector,
    required this.source,
    this.learnedSampleCount = 0,
    this.confidence = 0,
  });

  final List<double> featureVector;
  final PhotoLearningSource source;
  final int learnedSampleCount;
  final double confidence;

  PhotoLearningProfile copyWith({
    List<double>? featureVector,
    PhotoLearningSource? source,
    int? learnedSampleCount,
    double? confidence,
  }) {
    return PhotoLearningProfile(
      featureVector: featureVector ?? this.featureVector,
      source: source ?? this.source,
      learnedSampleCount: learnedSampleCount ?? this.learnedSampleCount,
      confidence: confidence ?? this.confidence,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'feature_vector': featureVector,
      'source': source.name,
      'learned_sample_count': learnedSampleCount,
      'confidence': confidence,
    };
  }

  factory PhotoLearningProfile.fromJson(Map<String, dynamic> json) {
    final rawFeatureVector = json['feature_vector'];

    return PhotoLearningProfile(
      featureVector: rawFeatureVector is List
          ? rawFeatureVector
                .map((item) => double.tryParse(item.toString()) ?? 0)
                .toList(growable: false)
          : const <double>[],
      source: _parsePhotoLearningSource(json['source']?.toString()),
      learnedSampleCount: _readInt(json['learned_sample_count']),
      confidence: _readDouble(json['confidence']),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }

    return other is PhotoLearningProfile &&
        _listEquals(other.featureVector, featureVector) &&
        other.source == source &&
        other.learnedSampleCount == learnedSampleCount &&
        other.confidence == confidence;
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(featureVector),
    source,
    learnedSampleCount,
    confidence,
  );
}

PhotoLearningSource _parsePhotoLearningSource(String? rawValue) {
  if (rawValue == null || rawValue.isEmpty) {
    return PhotoLearningSource.heuristic;
  }

  return PhotoLearningSource.values.firstWhere(
    (value) => value.name == rawValue,
    orElse: () => PhotoLearningSource.heuristic,
  );
}

int _readInt(Object? rawValue) {
  if (rawValue is int) {
    return rawValue;
  }

  if (rawValue is num) {
    return rawValue.round();
  }

  if (rawValue is String) {
    return int.tryParse(rawValue) ?? double.tryParse(rawValue)?.round() ?? 0;
  }

  return 0;
}

double _readDouble(Object? rawValue) {
  if (rawValue is double) {
    return rawValue;
  }

  if (rawValue is num) {
    return rawValue.toDouble();
  }

  if (rawValue is String) {
    return double.tryParse(rawValue) ?? 0;
  }

  return 0;
}

bool _listEquals(List<double> left, List<double> right) {
  if (left.length != right.length) {
    return false;
  }

  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) {
      return false;
    }
  }

  return true;
}
