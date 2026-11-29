import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_starter/src/app/di/dependencies_storage.dart';
import 'package:flutter_starter/src/core/widget/scope/scope.dart';

class DependenciesScope extends Scope {
  const DependenciesScope({
    required this.storage,
    required super.child,
    super.key,
  });

  static const DelegateAccess<_DependenciesScopeDelegate> _delegateOf =
      Scope.delegateOf<DependenciesScope, _DependenciesScopeDelegate>;

  final IDependenciesStorage storage;

  static IDependenciesStorage of(
    BuildContext context,
  ) => _delegateOf(context).storage;

  @override
  ScopeDelegate<DependenciesScope> createDelegate() =>
      _DependenciesScopeDelegate();
}

class _DependenciesScopeDelegate extends ScopeDelegate<DependenciesScope> {
  IDependenciesStorage get storage => widget.storage;

  @override
  void dispose() {
    unawaited(storage.close());
    super.dispose();
  }
}
