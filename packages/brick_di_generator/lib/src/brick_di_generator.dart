import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:brick_di/brick_di_core.dart';
import 'package:build/build.dart';
import 'package:glob/glob.dart';
import 'package:source_gen/source_gen.dart';

/// 为 AppModule 扫描应用 package 并生成集中式依赖注册代码。
class BrickDiGenerator extends Generator {
  /// 创建生成器。
  ///
  /// [scanPaths] 是相对于应用 package 根目录的源码目录。
  BrickDiGenerator({List<String> scanPaths = const ['lib']})
    : _scanPaths = List.unmodifiable(scanPaths);

  final List<String> _scanPaths;
  static const _moduleChecker = TypeChecker.typeNamed(
    AppModule,
    inPackage: 'brick_di',
  );
  static const _injectableChecker = TypeChecker.typeNamed(
    Injectable,
    inPackage: 'brick_di',
  );
  static const _injectChecker = TypeChecker.typeNamed(
    Inject,
    inPackage: 'brick_di',
  );
  static const _scopedChecker = TypeChecker.typeNamed(
    Scoped,
    inPackage: 'brick_di',
  );

  @override
  Future<String?> generate(LibraryReader library, BuildStep buildStep) async {
    final modules = library.annotatedWith(_moduleChecker).toList();
    if (modules.isEmpty) return null;
    if (modules.length > 1) {
      throw InvalidGenerationSourceError(
        'A Dart library can contain only one @AppModule.',
        element: modules[1].element,
      );
    }

    final module = modules.single.element;
    if (module is! ClassElement) {
      throw InvalidGenerationSourceError(
        '@AppModule can only annotate a class.',
        element: module,
      );
    }
    if (module.isPrivate) {
      throw InvalidGenerationSourceError(
        '@AppModule must annotate a public class.',
        element: module,
      );
    }

    final classes = <ClassElement>[];
    final assets = <AssetId>{};
    for (final path in _scanPaths) {
      assets.addAll(await buildStep.findAssets(Glob('$path/**.dart')).toList());
    }
    final sortedAssets = assets.toList()
      ..sort((left, right) => left.path.compareTo(right.path));
    final currentPackage = buildStep.inputId.package;
    for (final asset in sortedAssets) {
      if (asset.path.endsWith('.g.dart') ||
          asset.path.endsWith('.freezed.dart') ||
          asset.path.endsWith('.brick_di.dart')) {
        continue;
      }
      if (asset.package != currentPackage) continue;
      if (!await buildStep.resolver.isLibrary(asset)) continue;
      final scannedLibrary = await buildStep.resolver.libraryFor(asset);
      for (final item in LibraryReader(
        scannedLibrary,
      ).annotatedWith(_injectableChecker)) {
        final element = item.element;
        if (element is! ClassElement) {
          throw InvalidGenerationSourceError(
            '@Injectable can only annotate a class.',
            element: element,
          );
        }
        classes.add(element);
      }
    }
    classes.sort((left, right) {
      final library = left.library.uri.toString().compareTo(
        right.library.uri.toString(),
      );
      return library != 0
          ? library
          : left.displayName.compareTo(right.displayName);
    });

    final imports = <String, String>{};
    for (final type in classes) {
      _addImport(type.library, imports);
      final annotation = _injectableChecker.firstAnnotationOf(type);
      final reader = ConstantReader(annotation);
      if (!reader.read('as').isNull) {
        _addTypeImports(reader.read('as').typeValue, imports);
      }
      for (final constructor in type.constructors) {
        if (_injectChecker.hasAnnotationOf(constructor) ||
            constructor.name == 'new') {
          for (final parameter in constructor.formalParameters) {
            _addTypeImports(parameter.type, imports);
          }
        }
      }
      for (final field in type.fields.where(
        (field) => _injectChecker.hasAnnotationOf(field),
      )) {
        _addTypeImports(field.type, imports);
      }
      for (final method in type.methods.where(
        (method) => _injectChecker.hasAnnotationOf(method),
      )) {
        for (final parameter in method.formalParameters) {
          _addTypeImports(parameter.type, imports);
        }
      }
    }

    final prefixByLibrary = <String, String>{
      for (final entry in imports.entries) entry.key: entry.value,
    };
    final appRegistrations = <String>[];
    final scopeRegistrations = <String>[];
    for (final type in classes) {
      final registration = _registrationFor(type, prefixByLibrary);
      if (_scopedChecker.hasAnnotationOf(type)) {
        scopeRegistrations.add(registration);
      } else {
        appRegistrations.add(registration);
      }
    }

    final generatedImports = imports.entries
        .map((entry) => "import '${entry.key}' as ${entry.value};")
        .join('\n');
    final moduleName = module.displayName;
    return '''
// GENERATED CODE - DO NOT MODIFY BY HAND

import 'package:brick_di/brick_di.dart';
$generatedImports

extension ${moduleName}BrickDiRegistration on DependencyContainer {
  void register$moduleName() {
${appRegistrations.join('\n\n')}
  }

  void register${moduleName}Scope() {
${scopeRegistrations.join('\n\n')}
  }
}
''';
  }

  void _addTypeImports(DartType type, Map<String, String> imports) {
    if (type is InterfaceType) {
      _addImport(type.element.library, imports);
      for (final argument in type.typeArguments) {
        _addTypeImports(argument, imports);
      }
    } else if (type is FunctionType) {
      _addTypeImports(type.returnType, imports);
      for (final parameter in type.formalParameters) {
        _addTypeImports(parameter.type, imports);
      }
    }
  }

  void _addImport(LibraryElement library, Map<String, String> imports) {
    final uri = library.uri;
    if (uri.scheme != 'package' || uri.pathSegments.isEmpty) return;
    final importUri = uri.toString();
    imports.putIfAbsent(importUri, () => '_di${imports.length}');
  }

  String _typeName(DartType type, Map<String, String> prefixByLibrary) {
    if (type is InterfaceType) {
      final libraryUri = type.element.library.uri.toString();
      final prefix = prefixByLibrary[libraryUri];
      final name = type.element.displayName;
      final typeArguments = type.typeArguments;
      final typeArgumentNames = typeArguments
          .map((argument) => _typeName(argument, prefixByLibrary))
          .join(', ');
      final arguments = typeArguments.isEmpty ? '' : '<$typeArgumentNames>';
      final nullability = type.nullabilitySuffix.toString().endsWith('question')
          ? '?'
          : '';
      final qualifiedName = prefix == null ? name : '$prefix.$name';
      return '$qualifiedName$arguments$nullability';
    }
    if (type is FunctionType) {
      throw InvalidGenerationSourceError(
        'Function-typed constructor and injection dependencies are not supported.',
      );
    }
    return type.getDisplayString();
  }

  String _registrationFor(
    ClassElement type,
    Map<String, String> prefixByLibrary,
  ) {
    if (type.isPrivate) {
      throw InvalidGenerationSourceError(
        '@Injectable classes must be public.',
        element: type,
      );
    }
    if (type.isAbstract) {
      throw InvalidGenerationSourceError(
        '@Injectable cannot annotate an abstract class.',
        element: type,
      );
    }
    if (type.typeParameters.isNotEmpty) {
      throw InvalidGenerationSourceError(
        '@Injectable does not support generic classes.',
        element: type,
      );
    }

    final constructors = type.constructors;
    final injectedConstructors = constructors
        .where((constructor) => _injectChecker.hasAnnotationOf(constructor))
        .toList();
    if (injectedConstructors.length > 1) {
      throw InvalidGenerationSourceError(
        'Only one constructor can be annotated with @Inject.',
        element: type,
      );
    }

    final unnamedConstructors = constructors
        .where((item) => item.name == 'new')
        .toList();
    final constructor = injectedConstructors.isNotEmpty
        ? injectedConstructors.single
        : unnamedConstructors.isEmpty
        ? null
        : unnamedConstructors.single;
    if (constructor == null) {
      throw InvalidGenerationSourceError(
        'Mark one constructor with @Inject or provide an unnamed constructor.',
        element: type,
      );
    }
    if (constructor.name != 'new' && constructor.isPrivate) {
      throw InvalidGenerationSourceError(
        '@Inject constructors must be public.',
        element: constructor,
      );
    }

    final registrationReader = ConstantReader(
      _injectableChecker.firstAnnotationOf(type)!,
    );
    final aliasReader = registrationReader.read('as');
    final registrationType = aliasReader.isNull
        ? _typeName(type.thisType, prefixByLibrary)
        : _typeName(aliasReader.typeValue, prefixByLibrary);
    final singleton =
        _scopedChecker.hasAnnotationOf(type) ||
        registrationReader
                .read('lifetime')
                .objectValue
                .getField('index')
                ?.toIntValue() ==
            DependencyLifetime.singleton.index;
    final registerMethod = singleton
        ? 'registerLazySingleton'
        : 'registerFactory';
    final className = _typeName(type.thisType, prefixByLibrary);
    final constructorName = constructor.name == 'new'
        ? className
        : '$className.${constructor.name}';
    final constructorArguments = _argumentsFor(
      constructor.formalParameters,
      prefixByLibrary,
    );
    final injectedFields = type.fields
        .where((field) => _injectChecker.hasAnnotationOf(field))
        .toList();
    for (final field in injectedFields) {
      if (field.isStatic || field.isFinal || field.isPrivate) {
        throw InvalidGenerationSourceError(
          '@Inject fields must be public writable instance fields.',
          element: field,
        );
      }
    }
    final injectedMethods = type.methods
        .where((method) => _injectChecker.hasAnnotationOf(method))
        .toList();
    for (final method in injectedMethods) {
      if (method.isStatic || method.isPrivate) {
        throw InvalidGenerationSourceError(
          '@Inject methods must be public instance methods.',
          element: method,
        );
      }
      if (method.returnType.getDisplayString() != 'void') {
        throw InvalidGenerationSourceError(
          '@Inject methods must return void.',
          element: method,
        );
      }
    }

    final localName = '_${type.displayName}Instance';
    final memberInjection = [
      ...injectedFields.map(
        (field) =>
            '$localName.${field.displayName} = container.get<${_typeName(field.type, prefixByLibrary)}>();',
      ),
      ...injectedMethods.map(
        (method) =>
            '$localName.${method.displayName}(${_argumentsFor(method.formalParameters, prefixByLibrary)});',
      ),
    ];
    final returnInstance = memberInjection.isEmpty
        ? '$constructorName($constructorArguments)'
        : '() {\n'
              '        final $localName = $constructorName($constructorArguments);\n'
              '${memberInjection.map((line) => '        $line').join('\n')}\n'
              '        return $localName;\n'
              '      }()';

    return '''
    $registerMethod<$registrationType>(
      (container) => $returnInstance,
    );''';
  }

  String _argumentsFor(
    List<FormalParameterElement> parameters,
    Map<String, String> prefixByLibrary,
  ) => parameters
      .where((parameter) => parameter.isRequired)
      .map((parameter) {
        final value =
            'container.get<${_typeName(parameter.type, prefixByLibrary)}>()';
        return parameter.isNamed ? '${parameter.name!}: $value' : value;
      })
      .join(', ');
}
