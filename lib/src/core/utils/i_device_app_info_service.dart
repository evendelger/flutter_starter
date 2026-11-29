import 'package:flutter_starter/src/core/model/models/app_device_info.dart';

/// Информация о приложении и устройстве.
///
/// Получение идёт через платформенные каналы, поэтому значение ленивое:
/// запрашивается при первом обращении, а не на старте.
abstract interface class IDeviceAppInfoService {
  /// Информация о приложении и устройстве; кешируется после первого
  /// успешного получения
  Future<AppDeviceInfo> get info;
}
