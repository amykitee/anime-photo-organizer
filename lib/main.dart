import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

/// 应用入口。
///
/// 这里仅负责挂载最外层的 [ProviderScope]，让后续所有页面和业务模块
/// 都可以通过 Riverpod 获取状态，而不会把状态逻辑写进 Widget 树内部。
void main() {
  runApp(const ProviderScope(child: SmartAlbumApp()));
}
