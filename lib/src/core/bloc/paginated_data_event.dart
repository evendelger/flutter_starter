part of 'paginated_data_bloc.dart';

/// События [PaginatedDataBloc]
sealed class PaginatedDataEvent<T, P> {
  const PaginatedDataEvent();
}

/// Запрошена первая страница: старт, pull-to-refresh или новый [param]
final class PaginatedDataRequested<T, P> extends PaginatedDataEvent<T, P> {
  const PaginatedDataRequested({this.param});

  /// Фильтр списка; сохраняется в состоянии для следующих страниц
  final P? param;
}

/// Прокрутка дошла до конца списка — нужна следующая страница
final class PaginatedDataNextPageRequested<T, P>
    extends PaginatedDataEvent<T, P> {
  const PaginatedDataNextPageRequested();
}

/// Элементы изменились локально (удаление, правка) — без запроса
final class PaginatedDataItemsUpdated<T, P> extends PaginatedDataEvent<T, P> {
  const PaginatedDataItemsUpdated(this.items);

  final List<T> items;
}
