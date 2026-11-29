import 'package:freezed_annotation/freezed_annotation.dart';

part 'paginated.freezed.dart';

/// {@template paginated}
/// Страница списка — доменная модель, которую репозиторий возвращает
/// вместо `ApiResponse` с `meta`.
/// {@endtemplate}
@freezed
abstract class Paginated<T> with _$Paginated<T> {
  /// {@macro paginated}
  const factory Paginated({
    /// Элементы страницы
    required List<T> items,

    /// Есть ли следующая страница
    required bool hasMore,

    /// Всего элементов, если сервер его сообщает
    int? total,
  }) = _Paginated<T>;
}
