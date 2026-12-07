import 'dart:async';

import 'package:brick_viewmodel/brick_viewmodel.dart';
import 'package:brick_foundation/brick_foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('launch updates state and ViewModelStore owns lifecycle', () async {
    final store = ViewModelStore();
    final vm = store.getOrCreate('screen', _TestViewModel.new);

    await vm.launch(() async {});
    expect(vm.state, isA<Success>());

    expect(store.remove('screen'), isTrue);
    expect(vm.isDisposed, isTrue);
  });

  test('launchResult maps Result states', () async {
    final vm = _TestViewModel();

    final empty = await vm.launchResult<String>(
      () async => Result.empty<String>(),
    );
    expect(empty?.isEmpty, isTrue);
    expect(vm.state, isA<Empty>());

    final success = await vm.launchResult<String>(
      () async => Result.successValue<String>('ok'),
    );
    expect(success?.data, 'ok');
    expect(vm.state, isA<Success>());
  });

  test('cancelPendingTasks invalidates older task results', () async {
    final vm = _TestViewModel();
    final first = Completer<void>();
    final pending = vm.launch(() => first.future);

    vm.cancelPendingTasks();
    first.complete();
    await pending;

    expect(vm.state, isA<Loading>());
  });

  test('ViewModelStore supports lookup and contains checks', () {
    final store = ViewModelStore();
    final vm = store.getOrCreate('screen', _TestViewModel.new);

    expect(store.containsKey('screen'), isTrue);
    expect(store.get<_TestViewModel>('screen'), same(vm));
    expect(store.get<OtherViewModel>('screen'), isNull);
  });
}

class _TestViewModel extends ViewModel {}

class OtherViewModel extends ViewModel {}
