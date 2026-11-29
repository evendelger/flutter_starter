/// {@template notifications_repository}
/// Регистрация push-токена устройства на сервере.
///
/// Модуль уведомлений в шаблоне не подключён (см. `DeferredInitializer`),
/// поэтому методы — заглушки.
/// {@endtemplate}
abstract interface class INotificationsRepository {
  /// Отправить push-токен на сервер; без [token] берётся текущий токен FCM
  Future<void> registerPushToken({String? token});

  /// Удалить push-токен устройства на сервере (например, при выходе)
  Future<void> deletePushToken();
}
