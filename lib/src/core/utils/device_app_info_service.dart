import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_starter/src/core/model/models/app_device_info.dart';
import 'package:flutter_starter/src/core/utils/async_lazy.dart';
import 'package:flutter_starter/src/core/utils/i_device_app_info_service.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// {@template device_app_info_service}
/// [IDeviceAppInfoService] поверх `device_info_plus` и `package_info_plus`
/// {@endtemplate}
final class DeviceAppInfoService implements IDeviceAppInfoService {
  /// {@macro device_app_info_service}
  DeviceAppInfoService({DeviceInfoPlugin? deviceInfo})
    : _deviceInfo = deviceInfo ?? DeviceInfoPlugin();

  final DeviceInfoPlugin _deviceInfo;

  late final AsyncLazy<AppDeviceInfo> _info = AsyncLazy(_fetch);

  @override
  Future<AppDeviceInfo> get info => _info.value;

  Future<AppDeviceInfo> _fetch() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();

      return switch (defaultTargetPlatform) {
        TargetPlatform.android => _fromAndroid(
          await _deviceInfo.androidInfo,
          packageInfo,
        ),
        TargetPlatform.iOS => _fromIos(await _deviceInfo.iosInfo, packageInfo),
        final platform => throw UnsupportedError(
          'Платформа $platform не поддерживается',
        ),
      };
    } on PlatformException catch (e) {
      throw Exception('Failed to get device info: ${e.message}');
    }
  }

  static AppDeviceInfo _fromAndroid(
    AndroidDeviceInfo info,
    PackageInfo package,
  ) => AppDeviceInfo(
    platform: 'Android',
    deviceModel: info.model,
    osVersion: info.version.release,
    manufacturer: info.manufacturer,
    isPhysicalDevice: info.isPhysicalDevice,
    deviceId: info.id,
    appName: package.appName,
    packageName: package.packageName,
    appVersion: package.version,
    buildNumber: package.buildNumber,
  );

  static AppDeviceInfo _fromIos(IosDeviceInfo info, PackageInfo package) =>
      AppDeviceInfo(
        platform: 'iOS',
        deviceModel: info.modelName,
        osVersion: info.systemVersion,
        isPhysicalDevice: info.isPhysicalDevice,
        deviceId: info.identifierForVendor,
        appName: package.appName,
        packageName: package.packageName,
        appVersion: package.version,
        buildNumber: package.buildNumber,
      );
}
