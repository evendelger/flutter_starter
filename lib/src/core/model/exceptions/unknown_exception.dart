import 'package:flutter_starter/src/core/model/model.dart';

/// Непредвиденная ошибка — по сути баг: код бросил не [AppException].
///
/// Исходная ошибка к этому моменту уже залогирована, пользователь видит
/// общий текст «неизвестная ошибка».
final class UnknownException implements AppException {
  const UnknownException();
}
