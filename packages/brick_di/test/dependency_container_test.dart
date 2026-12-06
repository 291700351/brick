import 'package:brick_di/brick_di.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DependencyContainer', () {
    test('resolves registered singleton instances', () async {
      final container = DependencyContainer();
      final service = _Service();
      container.registerSingleton<_Service>(service);

      expect(container.get<_Service>(), same(service));
      expect(container.get<_Service>(), same(service));
      await container.close();
      expect(service.disposeCount, 1);
    });

    test('creates a lazy singleton once', () async {
      final container = DependencyContainer();
      var creations = 0;
      container.registerLazySingleton<_Service>((_) {
        creations++;
        return _Service();
      });

      final first = container.get<_Service>();
      expect(container.get<_Service>(), same(first));
      expect(creations, 1);

      await container.close();
      expect(first.disposeCount, 1);
    });

    test('creates a new factory instance for every resolution', () async {
      final container = DependencyContainer();
      var creations = 0;
      container.registerFactory<_Service>((_) {
        creations++;
        return _Service();
      });

      final first = container.get<_Service>();
      final second = container.get<_Service>();
      expect(first, isNot(same(second)));
      expect(creations, 2);

      await container.close();
      expect(first.disposeCount, 1);
      expect(second.disposeCount, 1);
    });

    test('resolves dependencies from child scope before parent', () async {
      final root = DependencyContainer();
      final rootService = _Service();
      final scopedService = _Service();
      root.registerSingleton<_Service>(rootService);
      final scope = root.createScope();
      scope.registerSingleton<_Service>(scopedService);

      expect(scope.get<_Service>(), same(scopedService));
      expect(root.get<_Service>(), same(rootService));
      await scope.close();
      expect(scopedService.disposeCount, 1);
      expect(rootService.disposeCount, 0);
      await root.close();
      expect(rootService.disposeCount, 1);
    });

    test('child scope falls back to parent registration', () async {
      final root = DependencyContainer();
      final service = _Service();
      root.registerSingleton<_Service>(service);
      final scope = root.createScope();

      expect(scope.get<_Service>(), same(service));
      await scope.close();
      expect(service.disposeCount, 0);
      await root.close();
      expect(service.disposeCount, 1);
    });

    test('allows explicit registration override', () async {
      final container = DependencyContainer();
      final initial = _Service();
      final replacement = _Service();
      container.registerSingleton<_Service>(initial);

      expect(
        () => container.registerSingleton<_Service>(replacement),
        throwsA(isA<DuplicateDependencyException>()),
      );
      container.registerSingleton<_Service>(replacement, override: true);
      expect(container.get<_Service>(), same(replacement));

      await container.close();
      expect(initial.disposeCount, 1);
      expect(replacement.disposeCount, 1);
    });

    test('reports missing dependencies', () {
      final container = DependencyContainer();
      expect(
        () => container.get<_Service>(),
        throwsA(isA<DependencyNotFoundException>()),
      );
    });

    test('detects circular factory resolution', () {
      final container = DependencyContainer();
      container.registerFactory<_Service>(
        (container) => container.get<_Service>(),
      );

      expect(
        () => container.get<_Service>(),
        throwsA(isA<CircularDependencyException>()),
      );
    });

    test('closes all children and reports disposal failures', () async {
      final container = DependencyContainer();
      final scope = container.createScope();
      var disposed = false;
      scope.registerSingleton<_Service>(
        _Service(),
        dispose: (_) => throw StateError('dispose failed'),
      );
      scope.registerSingleton<_OtherService>(
        _OtherService(() {
          disposed = true;
        }),
      );

      await expectLater(
        container.close(),
        throwsA(isA<DependencyDisposalException>()),
      );
      expect(scope.isClosed, isTrue);
      expect(disposed, isTrue);
      expect(container.isClosed, isTrue);
    });

    test('rejects use after close and close is idempotent', () async {
      final container = DependencyContainer();
      await container.close();
      await container.close();

      expect(container.isClosed, isTrue);
      expect(() => container.get<_Service>(), throwsA(isA<StateError>()));
    });
  });

  test('annotations expose dependency metadata', () {
    const annotation = Injectable(
      lifetime: DependencyLifetime.singleton,
      as: _Service,
    );
    expect(annotation.lifetime, DependencyLifetime.singleton);
    expect(annotation.as, _Service);
    expect(const Inject(), isA<Inject>());
    expect(const AppModule(), isA<AppModule>());
    expect(const Scoped(), isA<Scoped>());
  });

  testWidgets('DependencyScope creates and closes a page scope', (
    tester,
  ) async {
    final root = DependencyContainer();
    final service = _Service();

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: DependencyScope(
          parent: root,
          configure: (scope) => scope.registerSingleton<_Service>(service),
          child: Builder(
            builder: (context) => Text(
              '${DependencyScope.of(context).get<_Service>() == service}',
            ),
          ),
        ),
      ),
    );

    expect(find.text('true'), findsOneWidget);
    expect(service.disposeCount, 0);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(service.disposeCount, 1);
    expect(root.isClosed, isFalse);

    await root.close();
  });

  testWidgets('DependencyScope.value does not close the provided container', (
    tester,
  ) async {
    final container = DependencyContainer();

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: DependencyScope.value(
          container: container,
          child: Builder(
            builder: (context) =>
                Text('${DependencyScope.of(context) == container}'),
          ),
        ),
      ),
    );
    expect(find.text('true'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    expect(container.isClosed, isFalse);
    await container.close();
  });
}

class _Service implements Disposable {
  int disposeCount = 0;

  @override
  void dispose() => disposeCount++;
}

class _OtherService implements Closeable {
  _OtherService(this.onClose);

  final void Function() onClose;

  @override
  void close() => onClose();
}
