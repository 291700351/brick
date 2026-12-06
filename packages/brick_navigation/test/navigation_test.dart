import 'package:brick_navigation/brick_navigation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('typed route objects build and navigate to their page', (
    tester,
  ) async {
    final home = BrickRoute.noArgs(
      path: '/',
      builder: (context, state) => const Scaffold(body: Text('home')),
    );
    final user = BrickRoute.withArgs<String>(
      path: '/users/:id',
      pathParameters: (id) => {'id': id},
      builder: (context, state) =>
          Scaffold(body: Text(state.pathParameters['id']!)),
    );
    BrickRouter.initialize(routes: [home, user]);
    // addTearDown(BrickRouter.dispose);

    await tester.pumpWidget(
      MaterialApp.router(routerConfig: BrickRouter.router),
    );
    expect(find.text('home'), findsOneWidget);

    user.go('42');
    await tester.pumpAndSettle();
    expect(find.text('42'), findsOneWidget);
  });
}
