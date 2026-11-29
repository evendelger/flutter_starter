import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_starter/src/feature/auth/domain/model/auth_exception.dart';
import 'package:flutter_starter/src/feature/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/helpers.dart';

const _error = AuthException(AuthErrorType.signOut);

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository());
  tearDown(() => repository.dispose());

  AuthBloc build({bool isAuthenticated = true}) =>
      AuthBloc(authRepository: repository, isAuthenticated: isAuthenticated);

  group('AuthBloc', () {
    blocTest<AuthBloc, AuthState>(
      'AuthLogoutRequested: loading → гость + success',
      build: build,
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      // Статус сессии приходит из потока репозитория, поэтому порядок
      // «success» и «гость» не фиксирован — проверяем начало и итог
      expect: () => contains(
        const AuthState(isAuthenticated: true, status: AuthStatus.loading),
      ),
      verify: (bloc) => expect(
        bloc.state,
        const AuthState(isAuthenticated: false, status: AuthStatus.success),
      ),
    );

    blocTest<AuthBloc, AuthState>(
      'ошибка выхода — failure, сессия не меняется',
      setUp: () => repository.onSignOut = () async => throw _error,
      build: build,
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      expect: () => const [
        AuthState(isAuthenticated: true, status: AuthStatus.loading),
        AuthState(
          isAuthenticated: true,
          status: AuthStatus.failure,
          error: _error,
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'вход в репозитории меняет статус сессии',
      build: () => build(isAuthenticated: false),
      act: (_) => repository.emitSession(isAuthenticated: true),
      expect: () => const [AuthState(isAuthenticated: true)],
    );
  });
}
