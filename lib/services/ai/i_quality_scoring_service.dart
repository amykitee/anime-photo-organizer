import '../../models/photo_quality.dart';

/// 画质评分服务抽象接口。
///
/// 未来真实实现可以接入：
/// 1. 基于 TFLite 的图像质量评估模型；
/// 2. 规则打分与模型打分混合方案；
/// 3. 专门针对“真实质感”做二次纠偏的本地算法。
abstract interface class IQualityScoringService {
  /// 对单张图片执行画质评分，并返回结构化结果。
  Future<PhotoQuality> scorePhoto(String imagePath);
}
