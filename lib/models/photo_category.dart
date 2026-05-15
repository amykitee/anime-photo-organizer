enum PhotoCategoryType { person, landscape, other }

extension PhotoCategoryTypeX on PhotoCategoryType {
  String get displayName {
    return switch (this) {
      PhotoCategoryType.person => '人物',
      PhotoCategoryType.landscape => '风景',
      PhotoCategoryType.other => '其他',
    };
  }
}

class PhotoCategory {
  const PhotoCategory({
    required this.id,
    required this.name,
    required this.type,
    this.isSystemPreset = true,
  });

  final String id;
  final String name;
  final PhotoCategoryType type;
  final bool isSystemPreset;

  PhotoCategory copyWith({
    String? id,
    String? name,
    PhotoCategoryType? type,
    bool? isSystemPreset,
  }) {
    return PhotoCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      isSystemPreset: isSystemPreset ?? this.isSystemPreset,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'type': type.name,
      'is_system_preset': isSystemPreset,
    };
  }

  factory PhotoCategory.fromJson(Map<String, dynamic> json) {
    return PhotoCategory(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '未命名分类',
      type: parsePhotoCategoryType(json['type']?.toString()),
      isSystemPreset: _parseBool(json['is_system_preset']),
    );
  }

  @override
  String toString() {
    return 'PhotoCategory(id: $id, name: $name, type: ${type.name})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }

    return other is PhotoCategory &&
        other.id == id &&
        other.name == name &&
        other.type == type &&
        other.isSystemPreset == isSystemPreset;
  }

  @override
  int get hashCode => Object.hash(id, name, type, isSystemPreset);
}

PhotoCategoryType parsePhotoCategoryType(String? rawValue) {
  if (rawValue == null || rawValue.isEmpty) {
    return PhotoCategoryType.other;
  }

  if (rawValue == 'portrait') {
    return PhotoCategoryType.person;
  }

  return PhotoCategoryType.values.firstWhere(
    (value) => value.name == rawValue,
    orElse: () => PhotoCategoryType.other,
  );
}

bool _parseBool(Object? rawValue) {
  if (rawValue is bool) {
    return rawValue;
  }

  if (rawValue is num) {
    return rawValue != 0;
  }

  if (rawValue is String) {
    final normalized = rawValue.trim().toLowerCase();
    return normalized == 'true' || normalized == '1' || normalized == 'yes';
  }

  return true;
}
