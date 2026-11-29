import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_starter/src/core/bloc/bloc.dart';
import 'package:flutter_starter/src/core/extension/extension.dart';
import 'package:flutter_starter/src/core/widget/widget.dart';

class AppPaginatedCustomScrollView<T, P> extends StatefulWidget {
  const AppPaginatedCustomScrollView({
    required this.bloc,
    required this.itemBuilder,
    super.key,
    this.headerWidgets = const [],
    this.footerWidgets = const [],
    this.injectedWidgets = const {},
    this.globalLoadingWidget,
    this.errorWidget,
    this.emptyWidget,
    this.scrollThreshold = 200.0,
    this.padding = const EdgeInsets.all(8),
  });
  final PaginatedDataBloc<T, P> bloc;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final List<Widget> headerWidgets;
  final List<Widget> footerWidgets;
  final Map<int, Widget> injectedWidgets;
  final Widget? globalLoadingWidget;
  final Widget? errorWidget;
  final Widget? emptyWidget;
  final double scrollThreshold;
  final EdgeInsets padding;

  @override
  State<AppPaginatedCustomScrollView<T, P>> createState() =>
      _AppPaginatedCustomScrollViewState<T, P>();
}

class _AppPaginatedCustomScrollViewState<T, P>
    extends State<AppPaginatedCustomScrollView<T, P>> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);

    // Первая загрузка, если список ещё не запрашивали
    if (widget.bloc.state.status == DataStatus.initial) {
      widget.bloc.add(PaginatedDataRequested<T, P>());
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isBottom) {
      widget.bloc.add(PaginatedDataNextPageRequested<T, P>());
    }
  }

  bool get _isBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    return currentScroll >= (maxScroll - widget.scrollThreshold);
  }

  /// Перезагрузка с текущим фильтром; индикатор держится до ответа
  Future<void> _onRefresh() async {
    final bloc = widget.bloc
      ..add(
        PaginatedDataRequested<T, P>(param: widget.bloc.state.param),
      );
    await bloc.stream.firstWhere(
      (state) => !state.isLoading,
      orElse: () => bloc.state,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PaginatedDataBloc<T, P>, PaginatedDataState<T, P>>(
      bloc: widget.bloc,
      builder: (context, state) {
        final data = state.items;

        if (data.isEmpty) {
          return switch (state.status) {
            // Первая загрузка
            DataStatus.initial || DataStatus.loading =>
              widget.globalLoadingWidget ?? const AppLoader(),
            // Ошибка на пустом экране
            DataStatus.failure =>
              widget.errorWidget ??
                  Center(
                    child: Text(
                      switch (state.error) {
                        final error? => context.localizeError(error),
                        null => context.l10n.error,
                      },
                    ),
                  ),
            DataStatus.success =>
              widget.emptyWidget ?? Center(child: Text(context.l10n.emptyText)),
          };
        }

        // После ошибки лоадер скрыт: следующая прокрутка до конца — повтор
        final showBottomLoader =
            state.hasMore && state.status != DataStatus.failure;

        return RefreshIndicator(
          onRefresh: _onRefresh,
          child: CustomScrollView(
            clipBehavior: Clip.none,
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              ...widget.headerWidgets.map((w) => SliverToBoxAdapter(child: w)),
              SliverPadding(
                padding: widget.padding.copyWith(
                  bottom: context.mediaQuery.viewInsets.bottom + 120,
                ),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final item = data[index];
                      final itemWidget = widget.itemBuilder(
                        context,
                        item,
                        index,
                      );

                      if (widget.injectedWidgets.containsKey(index)) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            itemWidget,
                            widget.injectedWidgets[index]!,
                          ],
                        );
                      }
                      return itemWidget;
                    },
                    childCount: data.length,
                  ),
                ),
              ),
              if (showBottomLoader)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16).copyWith(
                      bottom: context.mediaQuery.viewInsets.bottom + 120,
                    ),
                    child: const AppLoader(),
                  ),
                ),
              ...widget.footerWidgets.map((w) => SliverToBoxAdapter(child: w)),
            ],
          ),
        );
      },
    );
  }
}
