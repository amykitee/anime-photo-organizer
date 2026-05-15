import 'package:photo_manager/photo_manager.dart';

/// 运行期媒体资源缓存。
///
/// 当前项目需要同时满足两件事：
/// 1. 持久层只保存轻量元数据，不直接保存大图字节；
/// 2. UI 在需要时还能恢复系统缩略图。
///
/// 因此这里维护一个“资产 ID -> AssetEntity”的轻量内存索引。
class PhotoAssetRegistry {
  final Map<String, AssetEntity> _cache = <String, AssetEntity>{};

  void cacheAssets(Iterable<AssetEntity> assets) {
    for (final asset in assets) {
      _cache[asset.id] = asset;
    }
  }

  AssetEntity? lookup(String assetId) => _cache[assetId];

  Future<AssetEntity?> resolve(String assetId) async {
    final cached = lookup(assetId);
    if (cached != null) {
      return cached;
    }

    final entity = await AssetEntity.fromId(assetId);
    if (entity != null) {
      _cache[assetId] = entity;
    }
    return entity;
  }
}
