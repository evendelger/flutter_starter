import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_starter/src/core/bloc/bloc.dart';
import 'package:flutter_starter/src/core/model/model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DataBloc', () {
    blocTest<DataBloc<int, void>, DataState<int>>(
      'DataRequested: loading → success, данные в состоянии',
      build: () => DataBloc(load: (_) async => 42),
      act: (bloc) => bloc.add(const DataRequested()),
      expect: () => const [
        DataState<int>(status: DataStatus.loading),
        DataState<int>(status: DataStatus.success, data: 42),
      ],
    );

    blocTest<DataBloc<int, void>, DataState<int>>(
      'ошибка не пульсирует: failure держится, данные остаются',
      build: () => DataBloc(load: (_) async => throw const NetworkException()),
      seed: () => const DataState(status: DataStatus.success, data: 1),
      act: (bloc) => bloc.add(const DataRequested()),
      expect: () => const [
        DataState<int>(status: DataStatus.loading, data: 1),
        DataState<int>(
          status: DataStatus.failure,
          data: 1,
          error: NetworkException(),
        ),
      ],
    );

    blocTest<DataBloc<int, void>, DataState<int>>(
      'не AppException — UnknownException вместо toString()',
      build: () => DataBloc(load: (_) async => throw StateError('')),
      act: (bloc) => bloc.add(const DataRequested()),
      expect: () => const [
        DataState<int>(status: DataStatus.loading),
        DataState<int>(status: DataStatus.failure, error: UnknownException()),
      ],
    );

    test('новый запрос отменяет незавершённый (restartable)', () async {
      final first = Completer<int>();
      final bloc = DataBloc<int, int>(
        load: (param) => param == 1 ? first.future : Future.value(param),
      )..add(const DataRequested(param: 1));
      await bloc.stream.first;

      bloc.add(const DataRequested(param: 2));
      await bloc.stream.firstWhere((s) => s.status == DataStatus.success);
      first.complete(1);
      await bloc.close();

      expect(bloc.state.data, 2);
    });
  });
}
