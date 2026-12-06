import 'dart:convert';
import 'dart:io';

import 'package:build/build.dart';
import 'package:build_test/build_test.dart';
// ignore: implementation_imports
import 'package:build_runner/src/internal.dart' show buildProcessState;
import 'package:brick_di_generator/builder.dart';
import 'package:package_config/package_config.dart';
import 'package:test/test.dart';

void main() {
  late PackageConfig packageConfig;

  setUpAll(() async {
    final configFile = File(
      '${Directory.current.path}/.dart_tool/package_config.json',
    ).absolute;
    packageConfig = await loadPackageConfig(configFile);
    buildProcessState.deserializeAndSet(
      jsonEncode({
        'packageConfigUri': configFile.uri.toString(),
        'dartSdkPath': Directory(Platform.resolvedExecutable)
            .parent
            .parent
            .path,
      }),
    );
  });

  test(
    'scans the app package and emits one module registration library',
    () async {
      final result = await testBuilder(
        brickDiBuilder(BuilderOptions.empty),
        {
          'brick_di|lib/brick_di_core.dart': File(
            '../brick_di/lib/brick_di_core.dart',
          ).readAsStringSync(),
          'brick_di|lib/src/annotations.dart': File(
            '../brick_di/lib/src/annotations.dart',
          ).readAsStringSync(),
          'brick_di|lib/src/dependency_container.dart': File(
            '../brick_di/lib/src/dependency_container.dart',
          ).readAsStringSync(),
          'brick_di_generator|lib/app_module.dart': '''
import 'package:brick_di/brick_di_core.dart';

@AppModule()
class AppDependencies {}
''',
          'brick_di_generator|lib/api_client.dart': '''
abstract interface class ApiClient {}
''',
          'brick_di_generator|lib/transport.dart': '''
import 'package:brick_di/brick_di_core.dart';

@Injectable()
class Transport {}
''',
          'brick_di_generator|lib/services.dart': '''
import 'package:brick_di/brick_di_core.dart';

import 'api_client.dart' as types;
import 'transport.dart';

@Injectable(
  lifetime: DependencyLifetime.singleton,
  as: types.ApiClient,
)
class ApiClientImpl implements types.ApiClient {
  ApiClientImpl(this.transport);
  final Transport transport;
}
''',
          'brick_di_generator|lib/page_controller.dart': '''
import 'package:brick_di/brick_di_core.dart';

import 'api_client.dart' as types;

@Scoped()
@Injectable()
class PageService {
  @Inject()
  PageService.named({required this.client});

  final types.ApiClient client;
}
''',
          'brick_di_generator|lib/member_injected.dart': '''
import 'package:brick_di/brick_di_core.dart';

import 'api_client.dart' as types;
import 'transport.dart';

@Injectable()
class MemberInjected {
  @Inject()
  late types.ApiClient client;

  @Inject()
  void initialize(Transport transport) {}
}
''',
        },
        rootPackage: 'brick_di_generator',
        flattenOutput: true,
        packageConfig: packageConfig,
        generateFor: {'brick_di_generator|lib/app_module.dart'},
      );

      expect(result.succeeded, isTrue, reason: result.errors.join('\n'));
      expect(result.outputs, hasLength(1));
      final generated = result.readerWriter.testing.readString(
        result.outputs.single,
      );

      expect(
        generated,
        contains('extension AppDependenciesBrickDiRegistration'),
      );
      expect(generated, contains('void registerAppDependencies()'));
      expect(generated, contains('void registerAppDependenciesScope()'));
      expect(generated, contains('registerLazySingleton<_di'));
      expect(generated, contains('registerFactory<_di'));
      expect(generated, contains("import 'package:brick_di_generator/"));
      expect(generated, contains('container.get<_di'));
      expect(generated, contains('.PageService.named(client:'));
      expect(generated, contains('registerFactory<_di'));
      expect(generated, contains('MemberInjectedInstance.client ='));
      expect(
        generated,
        contains('MemberInjectedInstance.initialize(container.get<_di'),
      );
      expect(generated, isNot(contains('part of')));
      expect(result.outputs.single.path, 'lib/app_module.brick_di.dart');
    },
  );

  test('does not generate a file without an AppModule annotation', () async {
    final result = await testBuilder(
      brickDiBuilder(BuilderOptions.empty),
      {
        'brick_di|lib/brick_di_core.dart': File(
          '../brick_di/lib/brick_di_core.dart',
        ).readAsStringSync(),
        'brick_di|lib/src/annotations.dart': File(
          '../brick_di/lib/src/annotations.dart',
        ).readAsStringSync(),
        'brick_di|lib/src/dependency_container.dart': File(
          '../brick_di/lib/src/dependency_container.dart',
        ).readAsStringSync(),
        'brick_di_generator|lib/other.dart': '''
import 'package:brick_di/brick_di_core.dart';

@Injectable()
class Unregistered {}
''',
      },
      rootPackage: 'brick_di_generator',
      flattenOutput: true,
      packageConfig: packageConfig,
      generateFor: {'brick_di_generator|lib/other.dart'},
    );

    expect(result.succeeded, isTrue, reason: result.errors.join('\n'));
    expect(result.outputs, isEmpty);
  });

  test('scans only the configured source directories', () async {
    final result = await testBuilder(
      brickDiBuilder(
        const BuilderOptions({
          'scan_paths': ['lib/selected'],
        }),
      ),
      {
        'brick_di|lib/brick_di_core.dart': File(
          '../brick_di/lib/brick_di_core.dart',
        ).readAsStringSync(),
        'brick_di|lib/src/annotations.dart': File(
          '../brick_di/lib/src/annotations.dart',
        ).readAsStringSync(),
        'brick_di|lib/src/dependency_container.dart': File(
          '../brick_di/lib/src/dependency_container.dart',
        ).readAsStringSync(),
        'brick_di_generator|lib/app_module.dart': '''
import 'package:brick_di/brick_di_core.dart';

@AppModule()
class AppDependencies {}
''',
        'brick_di_generator|lib/selected/service.dart': '''
import 'package:brick_di/brick_di_core.dart';

@Injectable()
class SelectedService {}
''',
        'brick_di_generator|lib/ignored/service.dart': '''
import 'package:brick_di/brick_di_core.dart';

@Injectable()
class IgnoredService {}
''',
      },
      rootPackage: 'brick_di_generator',
      flattenOutput: true,
      packageConfig: packageConfig,
      generateFor: {'brick_di_generator|lib/app_module.dart'},
    );

    expect(result.succeeded, isTrue, reason: result.errors.join('\n'));
    final generated = result.readerWriter.testing.readString(
      result.outputs.single,
    );
    expect(generated, contains('SelectedService'));
    expect(generated, isNot(contains('IgnoredService')));
  });
}
