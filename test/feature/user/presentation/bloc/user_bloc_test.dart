// Эталонный bloc-тест: blocTest + фейк репозитория из test/helpers/fakes.
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_starter/src/feature/user/domain/model/user.dart';
import 'package:flutter_starter/src/feature/user/domain/model/user_exception.dart';
import 'package:flutter_starter/src/feature/user/presentation/bloc/user_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/helpers.dart';

const _user = User(id: 1, name: 'Иван', phone: '+70000000000');
const _updated = User(id: 1, name: 'Иван Петров', phone: '+70000000000');
const _error = UserException(UserErrorType.getData);

void main() {
  late FakeUserRepository repository;

  setUp(() => repository = FakeUserRepository());
  tearDown(() => repository.dispose());

  UserBloc build({User? initialUser = _user}) =>
      UserBloc(userRepository: repository, initialUser: initialUser);

  group('UserBloc', () {
    test('стартует с пользователем из локальной БД', () async {
      final bloc = build();

      expect(bloc.state, const UserState(user: _user));
      await bloc.close();
    });

    blocTest<UserBloc, UserState>(
      'UserRefreshRequested: loading → success с новым профилем',
      setUp: () => repository.onGetUserData = () async => _updated,
      build: build,
      act: (bloc) => bloc.add(const UserRefreshRequested()),
      // Профиль приходит и ответом, и из потока БД — порядок между ними
      // не фиксирован, поэтому проверяем последовательность и итог
      expect: () => containsAllInOrder(const [
        UserState(status: UserStatus.loading, user: _user),
        UserState(status: UserStatus.success, user: _updated),
      ]),
      verify: (bloc) => expect(
        bloc.state,
        const UserState(status: UserStatus.success, user: _updated),
      ),
    );

    blocTest<UserBloc, UserState>(
      'ошибка остаётся в состоянии, профиль сохраняется',
      setUp: () => repository.onGetUserData = () async => throw _error,
      build: build,
      act: (bloc) => bloc.add(const UserRefreshRequested()),
      expect: () => const [
        UserState(status: UserStatus.loading, user: _user),
        UserState(status: UserStatus.failure, user: _user, error: _error),
      ],
    );

    blocTest<UserBloc, UserState>(
      'гость: UserRefreshRequested не ходит на сервер',
      build: () => build(initialUser: null),
      act: (bloc) => bloc.add(const UserRefreshRequested()),
      expect: () => const <UserState>[],
      verify: (_) => expect(repository.getUserDataCalls, 0),
    );

    blocTest<UserBloc, UserState>(
      'изменение в локальной БД попадает в состояние',
      build: build,
      act: (_) => repository.emitUser(null),
      expect: () => const [UserState()],
    );
  });
}
