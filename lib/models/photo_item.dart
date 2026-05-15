import 'photo_category.dart';
import 'photo_format_group.dart';
import 'photo_learning_profile.dart';
import 'photo_quality.dart';

class PhotoItem {
  PhotoItem({
    required this.id,
    required this.fileName,
    required this.absolutePath,
    required this.capturedAt,
    required this.width,
    required this.height,
    required this.fileSizeInBytes,
    required this.formatGroup,
    required this.createdAt,
    required this.updatedAt,
    this.thumbnailPath,
    this.assetEntityId,
    this.category,
    this.learningProfile,
    this.quality,
  });

  final String id;
  final String fileName;
  final String absolutePath;
  final String? thumbnailPath;
  final String? assetEntityId;
  final DateTime capturedAt;
  final int width;
  final int height;
  final int fileSizeInBytes;
  final PhotoFormatGroup formatGroup;
  final PhotoCategory? category;
  final PhotoLearningProfile? learningProfile;
  final PhotoQuality? quality;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get aspectRatio => height == 0 ? 1 : width / height;

  bool get isLandscape => width >= height;

  PhotoItem copyWith({
    String? id,
    String? fileName,
    String? absolutePath,
    String? thumbnailPath,
    String? assetEntityId,
    DateTime? capturedAt,
    int? width,
    int? height,
    int? fileSizeInBytes,
    PhotoFormatGroup? formatGroup,
    PhotoCategory? category,
    PhotoLearningProfile? learningProfile,
    PhotoQuality? quality,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool clearThumbnailPath = false,
    bool clearCategory = false,
    bool clearLearningProfile = false,
    bool clearQuality = false,
  }) {
    return PhotoItem(
      id: id ?? this.id,
      fileName: fileName ?? this.fileName,
      absolutePath: absolutePath ?? this.absolutePath,
      thumbnailPath: clearThumbnailPath
          ? null
          : thumbnailPath ?? this.thumbnailPath,
      assetEntityId: assetEntityId ?? this.assetEntityId,
      capturedAt: capturedAt ?? this.capturedAt,
      width: width ?? this.width,
      height: height ?? this.height,
      fileSizeInBytes: fileSizeInBytes ?? this.fileSizeInBytes,
      formatGroup: formatGroup ?? this.formatGroup,
      category: clearCategory ? null : category ?? this.category,
      learningProfile: clearLearningProfile
          ? null
          : learningProfile ?? this.learningProfile,
      quality: clearQuality ? null : quality ?? this.quality,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'file_name': fileName,
      'absolute_path': absolutePath,
      'thumbnail_path': thumbnailPath,
      'asset_entity_id': assetEntityId,
      'captured_at': capturedAt.toIso8601String(),
      'width': width,
      'height': height,
      'file_size_in_bytes': fileSizeInBytes,
      'format_group': formatGroup.name,
      'category': category?.toJson(),
      'learning_profile': learningProfile?.toJson(),
      'quality': quality?.toJson(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory PhotoItem.fromJson(Map<String, dynamic> json) {
    final categoryJson = json['category'];
    final learningProfileJson = json['learning_profile'];
    final qualityJson = json['quality'];

    return PhotoItem(
      id: json['id']?.toString() ?? '',
      fileName: json['file_name']?.toString() ?? '',
      absolutePath: json['absolute_path']?.toString() ?? '',
      thumbnailPath: json['thumbnail_path']?.toString(),
      assetEntityId: json['asset_entity_id']?.toString(),
      capturedAt:
          DateTime.tryParse(json['captured_at']?.toString() ?? '') ??
          DateTime.now(),
      width: _readInt(json['width']),
      height: _readInt(json['height']),
      fileSizeInBytes: _readInt(json['file_size_in_bytes']),
      formatGroup: parsePhotoFormatGroup(json['format_group']?.toString()),
      category: categoryJson is Map<String, dynamic>
          ? PhotoCategory.fromJson(categoryJson)
          : categoryJson is Map
          ? PhotoCategory.fromJson(Map<String, dynamic>.from(categoryJson))
          : null,
      learningProfile: learningProfileJson is Map<String, dynamic>
          ? PhotoLearningProfile.fromJson(learningProfileJson)
          : learningProfileJson is Map
          ? PhotoLearningProfile.fromJson(
              Map<String, dynamic>.from(learningProfileJson),
            )
          : null,
      quality: qualityJson is Map<String, dynamic>
          ? PhotoQuality.fromJson(qualityJson)
          : qualityJson is Map
          ? PhotoQuality.fromJson(Map<String, dynamic>.from(qualityJson))
          : null,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updated_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  @override
  String toString() {
    return 'PhotoItem(id: $id, fileName: $fileName, capturedAt: $capturedAt)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }

    return other is PhotoItem &&
        other.id == id &&
        other.fileName == fileName &&
        other.absolutePath == absolutePath &&
        other.thumbnailPath == thumbnailPath &&
        other.assetEntityId == assetEntityId &&
        other.capturedAt == capturedAt &&
        other.width == width &&
        other.height == height &&
        other.fileSizeInBytes == fileSizeInBytes &&
        other.formatGroup == formatGroup &&
        other.category == category &&
        other.learningProfile == learningProfile &&
        other.quality == quality &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    fileName,
    absolutePath,
    thumbnailPath,
    assetEntityId,
    capturedAt,
    width,
    height,
    fileSizeInBytes,
    formatGroup,
    category,
    learningProfile,
    quality,
    createdAt,
    updatedAt,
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
