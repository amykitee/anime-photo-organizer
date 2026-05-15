import 'photo_item.dart';

enum PhotoLibraryDataSource { liveScan, localCache }

extension PhotoLibraryDataSourceX on PhotoLibraryDataSource {
  String get label {
    return switch (this) {
      PhotoLibraryDataSource.liveScan => '实时扫描',
      PhotoLibraryDataSource.localCache => '本地缓存',
    };
  }
}

class PhotoLibrarySnapshot {
  const PhotoLibrarySnapshot({
    required this.photos,
    required this.source,
    required this.statusMessage,
  });

  final List<PhotoItem> photos;
  final PhotoLibraryDataSource source;
  final String statusMessage;

  PhotoLibrarySnapshot copyWith({
    List<PhotoItem>? photos,
    PhotoLibraryDataSource? source,
    String? statusMessage,
  }) {
    return PhotoLibrarySnapshot(
      photos: photos ?? this.photos,
      source: source ?? this.source,
      statusMessage: statusMessage ?? this.statusMessage,
    );
  }
}
