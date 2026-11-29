import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stream_transform/stream_transform.dart';

/// Трансформер событий: обработчик запускается после паузы [duration],
/// а незавершённый предыдущий отменяется (поиск по мере ввода).
///
/// Дополняет `sequential` / `droppable` / `restartable` из `bloc_concurrency`.
EventTransformer<Event> debounce<Event>(Duration duration) {
  return (events, mapper) => events.debounce(duration).switchMap(mapper);
}
