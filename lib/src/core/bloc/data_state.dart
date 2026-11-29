part of 'data_bloc.dart';

/// Состояние [DataBloc]
@freezed
abstract class DataState<T> with _$DataState<T> {
  const factory DataState({
    @Default(DataStatus.initial) DataStatus status,
    T? data,
    AppException? error,
  }) = _DataState<T>;

  const DataState._();

  bool get isLoading => status == DataStatus.loading;
}
