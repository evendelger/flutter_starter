import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_starter/src/core/bloc/data_status.dart';
import 'package:flutter_starter/src/core/model/model.dart';
import 'package:flutter_starter/src/core/utils/logger.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'paginated_data_bloc.freezed.dart';
part 'paginated_data_event.dart';
part 'paginated_data_state.dart';

/// Загрузчик страницы: репозиторий, который бросает только [AppException].
/// Страницы нумеруются с 1.
typedef PageLoader<T, P> = Future<Paginated<T>> Function(int page, P? param);

/// {@template paginated_data_bloc}
/// Bloc постраничного списка; виджет — `AppPaginatedCustomScrollView`.
///
/// - [PaginatedDataRequested] — первая страница (старт, pull-to-refresh,
///   новый фильтр): перезапускает загрузку (`restartable`), элементы до
///   ответа остаются на экране;
/// - [PaginatedDataNextPageRequested] — следующая: повторные события во время
///   загрузки отбрасываются (`droppable`), страница, запрошенная до
///   перезагрузки списка, не дописывается к новому списку.
/// {@endtemplate}
class PaginatedDataBloc<T, P>
    extends Bloc<PaginatedDataEvent<T, P>, PaginatedDataState<T, P>> {
  /// {@macro paginated_data_bloc}
  PaginatedDataBloc({required this._load}) : super(PaginatedDataState<T, P>()) {
    on<PaginatedDataRequested<T, P>>(
      _onRequested,
      transformer: restartable(),
    );
    on<PaginatedDataNextPageRequested<T, P>>(
      _onNextPageRequested,
      transformer: droppable(),
    );
    on<PaginatedDataItemsUpdated<T, P>>(_onItemsUpdated);
  }

  static const int _firstPage = 1;

  final PageLoader<T, P> _load;

  /// Номер выдачи: растёт с каждым запросом первой страницы
  int _generation = 0;

  Future<void> _onRequested(
    PaginatedDataRequested<T, P> event,
    Emitter<PaginatedDataState<T, P>> emit,
  ) async {
    _generation++;
    emit(
      state.copyWith(
        status: DataStatus.loading,
        param: event.param,
        error: null,
      ),
    );

    try {
      final page = await _load(_firstPage, event.param);
      emit(
        state.copyWith(
          status: DataStatus.success,
          items: page.items,
          hasMore: page.hasMore,
          page: _firstPage,
        ),
      );
    } on Object catch (error, stackTrace) {
      emit(_failure(error, stackTrace));
    }
  }

  Future<void> _onNextPageRequested(
    PaginatedDataNextPageRequested<T, P> event,
    Emitter<PaginatedDataState<T, P>> emit,
  ) async {
    if (state.status == DataStatus.initial || state.isLoading) return;
    if (!state.hasMore) return;

    final generation = _generation;
    final nextPage = state.page + 1;
    emit(state.copyWith(status: DataStatus.loading, error: null));

    try {
      final page = await _load(nextPage, state.param);
      if (generation != _generation) return;

      emit(
        state.copyWith(
          status: DataStatus.success,
          items: [...state.items, ...page.items],
          hasMore: page.hasMore,
          page: nextPage,
        ),
      );
    } on Object catch (error, stackTrace) {
      if (generation != _generation) return;
      emit(_failure(error, stackTrace));
    }
  }

  void _onItemsUpdated(
    PaginatedDataItemsUpdated<T, P> event,
    Emitter<PaginatedDataState<T, P>> emit,
  ) {
    emit(state.copyWith(items: event.items));
  }

  PaginatedDataState<T, P> _failure(Object error, StackTrace stackTrace) {
    if (error is AppException) {
      return state.copyWith(status: DataStatus.failure, error: error);
    }
    mainTalker.handle(
      error,
      stackTrace,
      'PaginatedDataBloc<$T>: ошибка не AppException',
    );
    return state.copyWith(
      status: DataStatus.failure,
      error: const UnknownException(),
    );
  }
}
