/// Фаза загрузки ресурса в `DataBloc` и `PaginatedDataBloc`
enum DataStatus {
  /// Ещё ничего не запрашивали
  initial,

  /// Запрос выполняется
  loading,

  /// Последний запрос завершился успешно
  success,

  /// Последний запрос завершился ошибкой — она в `state.error`
  failure,
}
