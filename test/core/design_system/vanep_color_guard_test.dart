import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const allowlistedFiles = {'lib/core/ui/google_logo.dart'};

final hardcodedColorPattern = RegExp(
  r'\bColor\s*\(|\bColor\.from[A-Za-z]+\s*\(|\bColors\.(?!transparent\b)[A-Za-z0-9_]+|\bCupertinoColors\.[A-Za-z0-9_]+',
);

final brightnessBranchPattern = RegExp(r'\bBrightness\.(dark|light)\b');

final rawThemeColorPattern = RegExp(
  r'\bcolorScheme\.|Theme\.of\([^)]+\)\.(disabledColor|hintColor|dividerColor|canvasColor|cardColor|primaryColor|scaffoldBackgroundColor)\b',
);

String normalizePath(String path) => path.replaceAll(r'\', '/');

bool shouldScanSourceFile(String relativePath) {
  if (!relativePath.endsWith('.dart')) return false;
  if (relativePath.endsWith('.g.dart') ||
      relativePath.endsWith('.freezed.dart')) {
    return false;
  }
  if (relativePath.startsWith('lib/core/design_system/')) return false;
  if (allowlistedFiles.contains(relativePath)) return false;
  return true;
}

List<String> findPatternViolations(
  Directory root,
  RegExp pattern, {
  required String kind,
}) {
  final violations = <String>[];
  final files =
      root
          .listSync(recursive: true)
          .whereType<File>()
          .map((file) => (file, normalizePath(file.path)))
          .where((entry) => shouldScanSourceFile(entry.$2))
          .toList()
        ..sort((a, b) => a.$2.compareTo(b.$2));

  for (final (file, relativePath) in files) {
    final lines = file.readAsLinesSync();
    for (var index = 0; index < lines.length; index++) {
      final trimmed = lines[index].trim();
      if (trimmed.startsWith('//')) continue;
      if (pattern.hasMatch(lines[index])) {
        violations.add('$relativePath:${index + 1} ($kind): $trimmed');
      }
    }
  }
  return violations;
}

void main() {
  test('no hardcoded colors exist outside core/design_system', () {
    final violations = findPatternViolations(
      Directory('lib'),
      hardcodedColorPattern,
      kind: 'hardcoded color',
    );

    expect(
      violations,
      isEmpty,
      reason:
          'Move theme-aware colors to VanepPalette and theme-invariant tokens '
          'to VanepColors (R10c):\n${violations.join('\n')}',
    );
  });

  test('no Brightness branching exists outside core/design_system', () {
    final violations = findPatternViolations(
      Directory('lib'),
      brightnessBranchPattern,
      kind: 'Brightness branch',
    );

    expect(
      violations,
      isEmpty,
      reason:
          'Add semantic tokens to VanepPalette instead of branching on '
          'Brightness (R10c):\n${violations.join('\n')}',
    );
  });

  test('no raw Theme colorScheme or legacy color shortcuts exist', () {
    final violations = findPatternViolations(
      Directory('lib'),
      rawThemeColorPattern,
      kind: 'raw Theme color',
    );

    expect(
      violations,
      isEmpty,
      reason:
          'Read semantic colors from context.palette instead of '
          'Theme.of(context).colorScheme / legacy Theme colors (R10c):\n'
          '${violations.join('\n')}',
    );
  });
}
