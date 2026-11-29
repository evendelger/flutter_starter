import 'package:flutter_starter/src/feature/notification/domain/repository/i_notifications_repository.dart';

/// {@macro notifications_repository}
final class NotificationsRepository implements INotificationsRepository {
  /// {@macro notifications_repository}
  const NotificationsRepository();

  // TODO(template): добавить эндпоинты регистрации и удаления токена
  // в `ClientApi`, принять `ClientApi` в конструкторе и вызвать их через
  // `apiCall`. Токен — `FirebaseMessaging.instance.getToken()`, модель
  // устройства и версия приложения — `DeviceAppInfoService`.
  @override
  Future<void> registerPushToken({String? token}) async {}

  @override
  Future<void> deletePushToken() async {}
}
