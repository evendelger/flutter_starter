import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_starter/src/core/model/model.dart';
import 'package:flutter_starter/src/feature/auth/domain/repository/i_auth_repository.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_bloc.freezed.dart';
part 'auth_event.dart';
part 'auth_state.dart';

/// {@template auth_bloc}
/// Статус сессии и операции авторизации.
///
/// Авторизация необязательна: `isAuthenticated == false` — штатный «гость».
/// {@endtemplate}
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  /// {@macro auth_bloc}
  AuthBloc({
    required this._authRepository,
    required bool isAuthenticated,
  }) : super(AuthState(isAuthenticated: isAuthenticated)) {
    on<AuthLogoutRequested>(_onLogoutRequested, transformer: droppable());
    on<_AuthSessionChanged>(_onSessionChanged);

    _sessionSubscription = _authRepository.watchIsAuthenticated().listen(
      (isAuthenticated) =>
          add(_AuthSessionChanged(isAuthenticated: isAuthenticated)),
    );
  }

  final IAuthRepository _authRepository;

  late final StreamSubscription<bool> _sessionSubscription;

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, error: null));

    try {
      await _authRepository.signOut();
      emit(state.copyWith(status: AuthStatus.success));
    } on AppException catch (error) {
      emit(state.copyWith(status: AuthStatus.failure, error: error));
    }
  }

  void _onSessionChanged(_AuthSessionChanged event, Emitter<AuthState> emit) {
    emit(state.copyWith(isAuthenticated: event.isAuthenticated));
  }

  @override
  Future<void> close() async {
    await _sessionSubscription.cancel();
    return super.close();
  }
}
