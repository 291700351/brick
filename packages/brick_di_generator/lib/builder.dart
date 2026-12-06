import 'package:build/build.dart';
import 'package:brick_di_generator/src/brick_di_generator.dart';
import 'package:source_gen/source_gen.dart';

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

/// 创建 Brick 依赖注入代码生成器。
Builder brickDiBuilder(BuilderOptions options) => LibraryBuilder(
  BrickDiGenerator(scanPaths: _scanPaths(options)),
  generatedExtension: '.brick_di.dart',
);
