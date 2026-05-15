import 'package:flutter/foundation.dart';
import 'package:photo_manager/photo_manager.dart';

/// 相册访问权限状态。
enum PhotoLibraryPermissionStatus {
  authorized,
  limited,
  denied,
  restricted,
  notDetermined,
  unsupported,
}

extension PhotoLibraryPermissionStatusX on PhotoLibraryPermissionStatus {
  bool get canReadAssets {
    return this == PhotoLibraryPermissionStatus.authorized ||
        this == PhotoLibraryPermissionStatus.limited;
  }

  String get description {
    return switch (this) {
      PhotoLibraryPermissionStatus.authorized => '已获得完整相册权限',
      PhotoLibraryPermissionStatus.limited => '已获得有限相册权限',
      PhotoLibraryPermissionStatus.denied => '用户拒绝了相册权限',
      PhotoLibraryPermissionStatus.restricted => '系统限制了相册访问',
      PhotoLibraryPermissionStatus.notDetermined => '尚未做出权限选择',
      PhotoLibraryPermissionStatus.unsupported => '当前平台不支持系统相册扫描',
    };
  }
}

/// 系统相册权限服务。
class PhotoLibraryPermissionService {
  const PhotoLibraryPermissionService();

  bool get isSupportedPlatform {
    if (kIsWeb) {
      return false;
    }

    return switch (defaultTargetPlatform) {
      TargetPlatform.android => true,
      TargetPlatform.iOS => true,
      TargetPlatform.macOS => true,
      TargetPlatform.fuchsia => false,
      TargetPlatform.linux => false,
      TargetPlatform.windows => false,
    };
  }

  Future<PhotoLibraryPermissionStatus> requestPermission() async {
    if (!isSupportedPlatform) {
      return PhotoLibraryPermissionStatus.unsupported;
    }

    final permissionState = await PhotoManager.requestPermissionExtend(
      requestOption: const PermissionRequestOption(
        iosAccessLevel: IosAccessLevel.readWrite,
        androidPermission: AndroidPermission(
          type: RequestType.image,
          mediaLocation: false,
        ),
      ),
    );

    return _mapPermissionState(permissionState);
  }

  Future<void> openSystemSettings() {
    return PhotoManager.openSetting();
  }

  PhotoLibraryPermissionStatus _mapPermissionState(
    PermissionState permissionState,
  ) {
    return switch (permissionState) {
      PermissionState.authorized => PhotoLibraryPermissionStatus.authorized,
      PermissionState.limited => PhotoLibraryPermissionStatus.limited,
      PermissionState.denied => PhotoLibraryPermissionStatus.denied,
      PermissionState.restricted => PhotoLibraryPermissionStatus.restricted,
      PermissionState.notDetermined =>
        PhotoLibraryPermissionStatus.notDetermined,
    };
  }
}
