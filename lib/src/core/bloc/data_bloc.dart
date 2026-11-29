import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_starter/src/core/bloc/data_status.dart';
import 'package:flutter_starter/src/core/model/model.dart';
import 'package:flutter_starter/src/core/utils/logger.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'data_bloc.freezed.dart';
part 'data_event.dart';
part 'data_state.dart';

/// Загрузчик ресурса: репозиторий, который бросает только [AppException]
typedef DataLoader<T, P> = Future<T> Function(P? param);

/// {@template data_bloc}
/// Bloc одного ресурса (профиль, детали, справочник).
///
/// [DataRequested] перезапускает загрузку: новый запрос отменяет
/// незавершённый (`restartable`). Данные сохраняются во всех состояниях,
/// ошибка лежит в `state.error` до следующего запроса.
///
/// ```dart
/// DataBloc<Profile, void>(load: (_) => repository.getProfile())
///   ..add(const DataRequested());
/// ```
/// {@endtemplate}
class DataBloc<T, P> extends Bloc<DataEvent<T, P>, DataState<T>> {
  /// {@macro data_bloc}
  DataBloc({required this._load}) : super(DataState<T>()) {
    on<DataRequested<T, P>>(_onRequested, transformer: restartable());
    on<DataUpdated<T, P>>(_onUpdated);
  }

  final DataLoader<T, P> _load;

  Future<void> _onRequested(
    DataRequested<T, P> event,
    Emitter<DataState<T>> emit,
  ) async {
    emit(state.copyWith(status: DataStatus.loading, error: null));

    try {
      final data = await _load(event.param);
      emit(state.copyWith(status: DataStatus.success, data: data));
    } on AppException catch (error) {
      emit(state.copyWith(status: DataStatus.failure, error: error));
    } on Object catch (error, stackTrace) {
      mainTalker.handle(
        error,
        stackTrace,
        'DataBloc<$T>: ошибка не AppException',
      );
      emit(
        state.copyWith(
          status: DataStatus.failure,
          error: const UnknownException(),
        ),
      );
    }
  }

  void _onUpdated(DataUpdated<T, P> event, Emitter<DataState<T>> emit) {
    emit(state.copyWith(status: DataStatus.success, data: event.data));
  }
}
