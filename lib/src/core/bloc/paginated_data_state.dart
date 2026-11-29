part of 'paginated_data_bloc.dart';

/// Состояние [PaginatedDataBloc]
@freezed
abstract class PaginatedDataState<T, P> with _$PaginatedDataState<T, P> {
  const factory PaginatedDataState({
    @Default(DataStatus.initial) DataStatus status,
    @Default([]) List<T> items,

    /// Есть ли ещё страницы; до первого ответа — `true`
    @Default(true) bool hasMore,

    /// Последняя загруженная страница; `0` — ни одной
    @Default(0) int page,

    /// Фильтр, с которым загружен список
    P? param,
    AppException? error,
  }) = _PaginatedDataState<T, P>;

  const PaginatedDataState._();

  bool get isLoading => status == DataStatus.loading;
}
