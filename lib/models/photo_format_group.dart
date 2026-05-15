enum PhotoFormatGroup { jpg, other }

extension PhotoFormatGroupX on PhotoFormatGroup {
  String get displayName {
    return switch (this) {
      PhotoFormatGroup.jpg => 'JPG / JPEG',
      PhotoFormatGroup.other => '其他格式',
    };
  }

  String get shortLabel {
    return switch (this) {
      PhotoFormatGroup.jpg => 'JPG',
      PhotoFormatGroup.other => '其他',
    };
  }
}

PhotoFormatGroup parsePhotoFormatGroup(String? rawValue) {
  if (rawValue == null || rawValue.isEmpty) {
    return PhotoFormatGroup.other;
  }

  return PhotoFormatGroup.values.firstWhere(
    (value) => value.name == rawValue,
    orElse: () => PhotoFormatGroup.other,
  );
}
