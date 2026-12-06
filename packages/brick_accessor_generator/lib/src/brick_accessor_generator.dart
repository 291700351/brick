import 'dart:async';

import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:brick_accessor/brick_accessor.dart';
import 'package:build/build.dart';
import 'package:glob/glob.dart';
import 'package:source_gen/source_gen.dart';

/// Accessor 扫描收集项
class _AccessorItem {
  final ClassElement clazz;
  final ConstructorElement constructor;
  final bool singleton;

  _AccessorItem({
    required this.clazz,
    required this.constructor,
    required this.singleton,
  });
}

/// 为 AppModule 扫描应用 package 并生成集中式依赖注册代码。
class _BrickAccessorGenerator extends Generator {
  /// @Accessor 注解检查器
  static const _accessorChecker = TypeChecker.typeNamed(
    Accessor,
    inPackage: 'brick_accessor',
  );

  /// @AccessorRoot 入口注解检查器
  static const _rootChecker = TypeChecker.typeNamed(
    AccessorRoot,
    inPackage: 'brick_accessor',
  );

  /// 扫描目录列表，默认 lib
  final List<String> _scanPaths;

  _BrickAccessorGenerator({List<String> scanPaths = const ['lib']})
    : _scanPaths = List.unmodifiable(scanPaths);

  //==Desc:=================================================================

  @override
  Future<String?> generate(LibraryReader library, BuildStep buildStep) async {

    final rootAnnots = library.annotatedWith(_rootChecker).toList();
    if (rootAnnots.isEmpty) return null;
    if (rootAnnots.length > 1) {
      throw InvalidGenerationSourceError(
        '只能有一个 @AccessorRoot',
        element: rootAnnots[1].element,
      );
    }

    final assets = <AssetId>{};
    for (final path in _scanPaths) {
      var list = await buildStep.findAssets(Glob('$path/**.dart')).toList();
      assets.addAll(list);
    }
    final sorted = assets.toList()..sort((a, b) => a.path.compareTo(b.path));
    final currentPkg = buildStep.inputId.package;
    log.info('current pkg: $currentPkg');
    final accessorItems = <_AccessorItem>[];
    for (final asset in sorted) {
      if (asset.path.endsWith('.g.dart') ||
          asset.path.endsWith('.freezed.dart') ||
          asset.path.endsWith('.brick_di.dart') ||
          asset.path.endsWith('.brick_get.dart')) {
        continue;
      }

      final uri = asset.uri;
      log.info("uri = $uri");
      if (uri.scheme == 'package') {
        final pkg = uri.pathSegments.first;
        if (pkg != currentPkg) continue;
      } else if (uri.scheme == 'dart') {
        continue;
      }
      if (!await buildStep.resolver.isLibrary(asset)) continue;
      final lib = await buildStep.resolver.libraryFor(asset);
      final libReader = LibraryReader(lib);

      for (final item in libReader.annotatedWith(_accessorChecker)) {
        final element = item.element;
        log.info('found @Accessor: ${element.displayName}'); // 新增日志

        if (element is! ClassElement) {
          throw InvalidGenerationSourceError(
            '@Accessor can only annotate a class.',
            element: element,
          );
        }
        log.info("2message ---> ");

        final annotation = item.annotation; // 直接拿 Annotated 自带的 annotation
        // final annotation = _accessorChecker.firstAnnotationOf(item);
        log.info("4message ---> ${annotation}");
        if (null == annotation) {
          continue;
        }    log.info("3message ---> ");
        final reader = ConstantReader(annotation.objectValue);
        //构造函数
        var constructor = reader.read("constructor");
        var targetConstructorName = constructor.isNull
            ? ""
            : reader.stringValue;
        final isSingleton = reader.read('singleton').boolValue;

        log.info("1message ---> ${constructor}");

        for (final constructor in element.constructors) {
          log.info("message ---> ${constructor.name}");

          if (
              constructor.name == 'new' ||
              constructor.name == targetConstructorName) {
            accessorItems.add(
              _AccessorItem(
                clazz: element,
                constructor: constructor,
                singleton: isSingleton,
              ),
            );
          }
        }
      }
    }
    if (accessorItems.isEmpty) {
      log.warning('⚠️ 没有收集到任何 @Accessor 标记的类，输出空文件');
      return '';
    }
    final imports = <String, String>{};
    for (final item in accessorItems) {
      _addImport(item.clazz.library, imports);
    }

    /// 类名转小驼峰
    /// LoginVM → loginVm
    /// UserRepository → userRepository
    String toLowerCamel(String name) {
      if (name.isEmpty) return name;
      return name[0].toLowerCase() + name.substring(1);
    }

    final codeLines = <String>[];
    for (final item in accessorItems) {
      final clazz = item.clazz;
      var constructor = item.constructor;
      var typeName = _typeName(clazz.thisType, imports);
      final accessorName = toLowerCamel(clazz.displayName);
      var constructorName = constructor.name ?? "";
      final ctorIdentifier = constructorName.isEmpty ? '' : '.$constructorName';
      final List<FormalParameterElement> params = constructor.formalParameters;
      final List<String> paramDecl = [];
      final List<String> paramPass = [];

      for (final p in params) {
        final pt = _typeName(p.type, imports);
        if (p.isNamed) {
          // 命名参数 {required xxx} / {xxx}
          if (p.isRequired) {
            paramDecl.add('{required $pt ${p.name}}');
          } else {
            paramDecl.add('$pt ${p.name}');
          }
          paramPass.add('${p.name}: ${p.name}');
        } else if (p.isOptionalPositional) {
          // 可选位置参数 [xxx]
          paramDecl.add('$pt ${p.name}');
          paramPass.add(p.name!);
        } else {
          // 普通位置参数
          paramDecl.add('$pt ${p.name}');
          paramPass.add(p.name!);
        }
      }

      final paramDeclStr = paramDecl.join(', ');
      final paramPassStr = paramPass.join(', ');
      final invoke = '$typeName$ctorIdentifier($paramPassStr)';

      if (item.singleton) {
        // 单例缓存版本
        codeLines.add('''
/// 单例访问器：${clazz.displayName}
/// 构造：${constructorName.isEmpty ? '默认构造' : '命名构造 .$constructorName'}
$typeName? _\$$accessorName;
$typeName get $accessorName => _\$$accessorName ??= $invoke;
''');
      } else {
        if (params.isEmpty) {
          // 无参普通 getter
          codeLines.add('''
/// 访问器：${clazz.displayName}
/// 构造：${constructorName.isEmpty ? '默认构造' : '命名构造 .$constructorName'}
$typeName get $accessorName => $invoke;
''');
        } else {
          // 带参工厂函数
          codeLines.add('''
/// 访问器：${clazz.displayName}
/// 构造：${constructorName.isEmpty ? '默认构造' : '命名构造 .$constructorName'}
$typeName $accessorName($paramDeclStr) => $invoke;
''');
        }
      }
    }

    final importStr = imports.entries
        .map((e) => "import '${e.key}' as ${e.value};")
        .join('\n');

    return '''
// GENERATED CODE - DO NOT MODIFY BY HAND
// 生成器：AccessorGenerator
// 说明：本文件由 @Accessor 注解自动生成，禁止手动修改
$importStr

${codeLines.join('\n')}
''';
  }

  /// 添加导入记录
  void _addImport(LibraryElement library, Map<String, String> imports) {
    final uri = library.uri;
    String importUri;
    if (uri.scheme == 'package') {
      importUri = uri.toString();
    } else if (uri.scheme == 'file') {
      final segments = uri.pathSegments;
      if (segments.isEmpty) return;
      importUri = 'package:${segments.join('/')}';
    } else {
      return;
    }
    imports.putIfAbsent(importUri, () => '_acc${imports.length}');
  }

  /// 转换 DartType 为带别名的类型字符串
  String _typeName(DartType type, Map<String, String> prefixByLibrary) {
    if (type is InterfaceType) {
      final libUri = type.element.library.uri.toString();
      final prefix = prefixByLibrary[libUri];
      final name = type.element.displayName;
      final args = type.typeArguments
          .map((t) => _typeName(t, prefixByLibrary))
          .join(', ');
      final argStr = args.isEmpty ? '' : '<$args>';
      final nullSuffix = type.nullabilitySuffix.toString().endsWith('question')
          ? '?'
          : '';
      final qualified = prefix == null ? name : '$prefix.$name';
      return '$qualified$argStr$nullSuffix';
    }
    return type.getDisplayString();
  }
}

/// builder 入口工厂方法

List<String> _scanPaths(BuilderOptions options) {
  final configuredPaths = options.config['scan_paths'];
  if (configuredPaths == null) return const ['lib'];
  if (configuredPaths is! List || configuredPaths.isEmpty) {
    throw ArgumentError.value(
      configuredPaths,
      'scan_paths',
      'Must be a non-empty list of package-relative directories.',
    );
  }

  return configuredPaths
      .map((path) {
        if (path is! String || path.trim().isEmpty) {
          throw ArgumentError.value(
            path,
            'scan_paths',
            'Each scan path must be a non-empty directory path.',
          );
        }

        final normalizedPath = path
            .trim()
            .replaceAll(r'\', '/')
            .replaceAll(RegExp(r'/+$'), '');
        final segments = normalizedPath.split('/');
        if (normalizedPath.isEmpty ||
            normalizedPath.startsWith('/') ||
            normalizedPath.contains(RegExp(r'[*?{}\[\]]')) ||
            segments.any(
              (segment) => segment.isEmpty || segment == '..' || segment == '.',
            )) {
          throw ArgumentError.value(
            path,
            'scan_paths',
            'Paths must be relative directories without glob patterns.',
          );
        }
        return normalizedPath;
      })
      .toList(growable: false);
}

///
Builder accessorBuilder(BuilderOptions options) {
  return LibraryBuilder(
    _BrickAccessorGenerator(scanPaths: _scanPaths(options)),
    generatedExtension: '.brick_get.dart',
  );
}
