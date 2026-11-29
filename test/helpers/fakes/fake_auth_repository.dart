import 'dart:async';

import 'package:flutter_starter/src/feature/auth/domain/repository/i_auth_repository.dart';

/// Фейк [IAuthRepository]: статус сессии — [StreamController],
/// выход — [onSignOut]. Тест закрывает его через [dispose].
final class FakeAuthRepository implements IAuthRepository {
  FakeAuthRepository({this.onSignOut});

  final StreamController<bool> _session = StreamController.broadcast();

  /// Поведение [signOut]; по умолчанию — завершение сессии
  Future<void> Function()? onSignOut;

  void emitSession({required bool isAuthenticated}) =>
      _session.add(isAuthenticated);

  @override
  Stream<bool> watchIsAuthenticated() => _session.stream;

  @override
  Future<void> signOut() async {
    if (onSignOut case final onSignOut?) return onSignOut();
    emitSession(isAuthenticated: false);
  }

  Future<void> dispose() => _session.close();
}
