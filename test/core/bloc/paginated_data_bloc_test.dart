import 'dart:async';

import 'package:flutter_starter/src/core/bloc/bloc.dart';
import 'package:flutter_starter/src/core/model/model.dart';
import 'package:flutter_test/flutter_test.dart';

/// Страница из двух элементов: `page * 10 + 1`, `page * 10 + 2`; последняя — 2
Future<Paginated<int>> _load(int page, String? param) async => Paginated(
  items: [page * 10 + 1, page * 10 + 2],
  hasMore: page < 2,
);

Future<PaginatedDataState<int, String>> _settled(
  PaginatedDataBloc<int, String> bloc,
) => bloc.stream.firstWhere((s) => !s.isLoading);

void main() {
  group('PaginatedDataBloc', () {
    test('первая и следующая страницы склеиваются', () async {
      final bloc = PaginatedDataBloc<int, String>(load: _load)
        ..add(const PaginatedDataRequested(param: 'q'));
      await _settled(bloc);

      bloc.add(const PaginatedDataNextPageRequested());
      final state = await _settled(bloc);

      expect(state.items, [11, 12, 21, 22]);
      expect(state.page, 2);
      expect(state.hasMore, isFalse);
      expect(state.param, 'q');
      await bloc.close();
    });

    test('после последней страницы запросов нет', () async {
      var calls = 0;
      final bloc = PaginatedDataBloc<int, String>(
        load: (page, param) {
          calls++;
          return Future.value(const Paginated(items: [1], hasMore: false));
        },
      )..add(const PaginatedDataRequested());
      await _settled(bloc);

      bloc.add(const PaginatedDataNextPageRequested());
      await bloc.close();

      expect(calls, 1);
    });

    test('ошибка следующей страницы сохраняет загруженное', () async {
      final bloc = PaginatedDataBloc<int, String>(
        load: (page, param) =>
            page == 1 ? _load(page, param) : throw const NetworkException(),
      )..add(const PaginatedDataRequested());
      await _settled(bloc);

      bloc.add(const PaginatedDataNextPageRequested());
      final state = await _settled(bloc);

      expect(state.status, DataStatus.failure);
      expect(state.error, isA<NetworkException>());
      expect(state.items, [11, 12]);
      expect(state.page, 1);
      await bloc.close();
    });

    test('страница, запрошенная до перезагрузки, не дописывается', () async {
      final staleNextPage = Completer<Paginated<int>>();
      final bloc = PaginatedDataBloc<int, String>(
        load: (page, param) =>
            page == 2 ? staleNextPage.future : _load(page, param),
      )..add(const PaginatedDataRequested(param: 'a'));
      await _settled(bloc);

      bloc
        ..add(const PaginatedDataNextPageRequested())
        ..add(const PaginatedDataRequested(param: 'b'));
      await bloc.stream.firstWhere(
        (s) => s.param == 'b' && s.status == DataStatus.success,
      );
      staleNextPage.complete(const Paginated(items: [99], hasMore: false));
      await bloc.close();

      expect(bloc.state.items, [11, 12]);
      expect(bloc.state.param, 'b');
    });
  });
}
