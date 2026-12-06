import 'package:brick_viewmodel/brick_viewmodel.dart';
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
}

class _TestViewModel extends ViewModel {}
