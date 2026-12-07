import 'package:brick_ui/brick_ui.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('default empty state renders its message', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) =>
              Scaffold(body: DefaultStateWidgets.empty(context)),
        ),
      ),
    );

    expect(find.text('暂无数据'), findsOneWidget);
  });

  testWidgets('default states use the app locale', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: BrickLocalizations.localizationsDelegates,
        supportedLocales: BrickLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                DefaultStateWidgets.empty(context),
                DefaultStateWidgets.error(
                  context,
                  e: AppException.localized(1, BrickMessage.requestTimeout),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('No data available'), findsOneWidget);
    expect(find.text('Request timed out. Please try again.'), findsOneWidget);
  });

  testWidgets('runAsync ignores success callback after widget unmount', (
    tester,
  ) async {
    final completer = Completer<int>();
    var callbackCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => context.runAsync(
              () => completer.future,
              onSuccess: (context, value) => callbackCalled = true,
            ),
            child: const Text('run'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('run'));
    await tester.pumpWidget(const SizedBox());
    completer.complete(1);
    await tester.pump();

    expect(callbackCalled, isFalse);
  });
}
