import 'dart:async';

import 'package:flutter_starter/src/feature/user/domain/model/user.dart';

abstract class IUserDao {
  Stream<User?> get user;

  FutureOr<User?> getUser();

  Future<void> upsertUser(User user);

  Future<void> removeAll();
}
