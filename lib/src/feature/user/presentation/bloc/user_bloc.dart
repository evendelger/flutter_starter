import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_starter/src/core/model/model.dart';
import 'package:flutter_starter/src/feature/user/domain/model/user.dart';
import 'package:flutter_starter/src/feature/user/domain/repository/i_user_repository.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_bloc.freezed.dart';
part 'user_event.dart';
part 'user_state.dart';

/// {@template user_bloc}
/// Профиль текущего пользователя — единственный источник правды о нём.
///
/// Профиль приходит из локальной БД (`IUserRepository.watchUser`), сервер
/// только обновляет её. Авторизация необязательна: `state.user == null` —
/// штатный «гость».
/// {@endtemplate}
class UserBloc extends Bloc<UserEvent, UserState> {
  /// {@macro user_bloc}
  UserBloc({
    required this._userRepository,
    required User? initialUser,
  }) : super(UserState(user: initialUser)) {
    on<UserRefreshRequested>(_onRefreshRequested, transformer: droppable());
    on<_UserChanged>(_onChanged);

    _userSubscription = _userRepository.watchUser().listen(
      (user) => add(_UserChanged(user)),
    );
  }

  final IUserRepository _userRepository;

  late final StreamSubscription<User?> _userSubscription;

  Future<void> _onRefreshRequested(
    UserRefreshRequested event,
    Emitter<UserState> emit,
  ) async {
    if (state.user == null) return;

    emit(state.copyWith(status: UserStatus.loading, error: null));

    try {
      final user = await _userRepository.getUserData();
      emit(state.copyWith(status: UserStatus.success, user: user));
    } on AppException catch (error) {
      emit(state.copyWith(status: UserStatus.failure, error: error));
    }
  }

  void _onChanged(_UserChanged event, Emitter<UserState> emit) {
    emit(state.copyWith(user: event.user));
  }

  @override
  Future<void> close() async {
    await _userSubscription.cancel();
    return super.close();
  }
}
