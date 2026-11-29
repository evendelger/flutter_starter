import 'package:drift/drift.dart';
import 'package:flutter_starter/src/app/database/app_database.dart';
import 'package:flutter_starter/src/feature/user/data/database/i_user_dao.dart';
import 'package:flutter_starter/src/feature/user/data/database/users.dart';
import 'package:flutter_starter/src/feature/user/data/mapper/user_db_mapper.dart';
import 'package:flutter_starter/src/feature/user/domain/model/user.dart';

part 'user_dao.g.dart';

@DriftAccessor(tables: [Users])
class UserDao extends DatabaseAccessor<AppDatabase>
    with _$UserDaoMixin
    implements IUserDao {
  UserDao(super.attachedDatabase);

  @override
  Future<void> upsertUser(User data) async {
    await into(users).insertOnConflictUpdate(data.toDb());
  }

  @override
  Stream<User?> get user => select(users).watchSingleOrNull().map((db) {
    if (db == null) return null;
    return db.toDomain();
  });

  @override
  Future<User?> getUser() async {
    final userDb = await select(users).getSingleOrNull();

    return userDb?.toDomain();
  }

  @override
  Future<void> removeAll() => delete(users).go();
}
