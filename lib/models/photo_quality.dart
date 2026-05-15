enum PhotoQualityTier { fiveStar, fourStar, threeStar, twoStar, oneStar }

extension PhotoQualityTierX on PhotoQualityTier {
  int get starCount {
    return switch (this) {
      PhotoQualityTier.fiveStar => 5,
      PhotoQualityTier.fourStar => 4,
      PhotoQualityTier.threeStar => 3,
      PhotoQualityTier.twoStar => 2,
      PhotoQualityTier.oneStar => 1,
    };
  }

  String get displayName => '$starCount 星';
}

class PhotoQuality {
  PhotoQuality({
    required int totalScore,
    required int sharpnessScore,
    required int exposureScore,
    required int compositionScore,
    required int textureFidelityScore,
    required this.scoredAt,
  }) : totalScore = _clampScore(totalScore),
       sharpnessScore = _clampScore(sharpnessScore),
       exposureScore = _clampScore(exposureScore),
       compositionScore = _clampScore(compositionScore),
       textureFidelityScore = _clampScore(textureFidelityScore);

  final int totalScore;
  final int sharpnessScore;
  final int exposureScore;
  final int compositionScore;
  final int textureFidelityScore;
  final DateTime scoredAt;

  factory PhotoQuality.create({
    required int sharpnessScore,
    required int exposureScore,
    required int compositionScore,
    required int textureFidelityScore,
    DateTime? scoredAt,
  }) {
    final totalScore = _calculateWeightedTotal(
      sharpnessScore: sharpnessScore,
      exposureScore: exposureScore,
      compositionScore: compositionScore,
      textureFidelityScore: textureFidelityScore,
    );

    return PhotoQuality(
      totalScore: totalScore,
      sharpnessScore: sharpnessScore,
      exposureScore: exposureScore,
      compositionScore: compositionScore,
      textureFidelityScore: textureFidelityScore,
      scoredAt: scoredAt ?? DateTime.now(),
    );
  }

  PhotoQualityTier get tier {
    if (totalScore >= 90) {
      return PhotoQualityTier.fiveStar;
    }
    if (totalScore >= 78) {
      return PhotoQualityTier.fourStar;
    }
    if (totalScore >= 62) {
      return PhotoQualityTier.threeStar;
    }
    if (totalScore >= 42) {
      return PhotoQualityTier.twoStar;
    }
    return PhotoQualityTier.oneStar;
  }

  int get starCount => tier.starCount;

  PhotoQuality copyWith({
    int? totalScore,
    int? sharpnessScore,
    int? exposureScore,
    int? compositionScore,
    int? textureFidelityScore,
    DateTime? scoredAt,
  }) {
    return PhotoQuality(
      totalScore: totalScore ?? this.totalScore,
      sharpnessScore: sharpnessScore ?? this.sharpnessScore,
      exposureScore: exposureScore ?? this.exposureScore,
      compositionScore: compositionScore ?? this.compositionScore,
      textureFidelityScore: textureFidelityScore ?? this.textureFidelityScore,
      scoredAt: scoredAt ?? this.scoredAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'total_score': totalScore,
      'sharpness_score': sharpnessScore,
      'exposure_score': exposureScore,
      'composition_score': compositionScore,
      'texture_fidelity_score': textureFidelityScore,
      'scored_at': scoredAt.toIso8601String(),
    };
  }

  factory PhotoQuality.fromJson(Map<String, dynamic> json) {
    final sharpnessScore = _readInt(json['sharpness_score']);
    final exposureScore = _readInt(json['exposure_score']);
    final compositionScore = _readInt(json['composition_score']);
    final textureFidelityScore = _readInt(json['texture_fidelity_score']);
    final hasStoredTotalScore = json.containsKey('total_score');

    return PhotoQuality(
      totalScore: hasStoredTotalScore
          ? _readInt(json['total_score'])
          : _calculateWeightedTotal(
              sharpnessScore: sharpnessScore,
              exposureScore: exposureScore,
              compositionScore: compositionScore,
              textureFidelityScore: textureFidelityScore,
            ),
      sharpnessScore: sharpnessScore,
      exposureScore: exposureScore,
      compositionScore: compositionScore,
      textureFidelityScore: textureFidelityScore,
      scoredAt:
          DateTime.tryParse(json['scored_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }

    return other is PhotoQuality &&
        other.totalScore == totalScore &&
        other.sharpnessScore == sharpnessScore &&
        other.exposureScore == exposureScore &&
        other.compositionScore == compositionScore &&
        other.textureFidelityScore == textureFidelityScore &&
        other.scoredAt == scoredAt;
  }

  @override
  int get hashCode => Object.hash(
    totalScore,
    sharpnessScore,
    exposureScore,
    compositionScore,
    textureFidelityScore,
    scoredAt,
  );
}

int _calculateWeightedTotal({
  required int sharpnessScore,
  required int exposureScore,
  required int compositionScore,
  required int textureFidelityScore,
}) {
  final weightedScore =
      sharpnessScore * 0.35 +
      exposureScore * 0.20 +
      compositionScore * 0.20 +
      textureFidelityScore * 0.25;
  return _clampScore(weightedScore.round());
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
