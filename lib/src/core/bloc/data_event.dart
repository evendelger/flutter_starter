part of 'data_bloc.dart';

/// События [DataBloc]
sealed class DataEvent<T, P> {
  const DataEvent();
}

/// Запрошена загрузка ресурса — первая или повторная
final class DataRequested<T, P> extends DataEvent<T, P> {
  const DataRequested({this.param});

  /// Параметр загрузчика (id, фильтр)
  final P? param;
}

/// Данные изменились локально (после редактирования) — без запроса
final class DataUpdated<T, P> extends DataEvent<T, P> {
  const DataUpdated(this.data);

  final T data;
}
