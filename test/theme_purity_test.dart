import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Phase 1: Theme Purity & Architecture Tests', () {
    test('Zero hard-coded colors or Colors.* outside lib/theme and lib/l10n', () {
      final libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue, reason: 'lib directory must exist');

      final violations = <String>[];
      final colorHexRegex = RegExp(r'\bColor\(0x[0-9a-fA-F]+');
      final colorsEnumRegex = RegExp(r'\bColors\.(?!transparent\b)[a-zA-Z0-9]+');

      // Theme-specific copy that should only live in lib/theme or lib/l10n
      final themeCopyPhrases = [
        'The night is listening',
        'Wake up, Neo',
        'In every melody, my heart beats',
        'Welcome back to the grid',
        'Pure acoustic darkness',
      ];

      for (final file in libDir.listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.dart')) continue;

        final normalizedPath = file.path.replaceAll('\\', '/');
        if (normalizedPath.contains('lib/theme/') || normalizedPath.contains('lib/l10n/')) {
          continue;
        }

        final lines = file.readAsLinesSync();
        for (int i = 0; i < lines.length; i++) {
          final line = lines[i];

          // Check for hard-coded hex colors
          final hexMatch = colorHexRegex.firstMatch(line);
          if (hexMatch != null) {
            violations.add('$normalizedPath:${i + 1} found hardcoded hex: ${hexMatch.group(0)}');
          }

          // Check for Colors.* (except Colors.transparent)
          final colorsMatch = colorsEnumRegex.firstMatch(line);
          if (colorsMatch != null) {
            violations.add('$normalizedPath:${i + 1} found Colors.*: ${colorsMatch.group(0)}');
          }

          // Check for theme-specific copy
          for (final phrase in themeCopyPhrases) {
            if (line.contains(phrase)) {
              violations.add('$normalizedPath:${i + 1} found theme-specific copy "$phrase"');
            }
          }
        }
      }

      if (violations.isNotEmpty) {
        fail(
          'Found ${violations.length} theme purity violations outside lib/theme:\n'
          '${violations.join('\n')}\n'
          'All colors must be accessed via context.soniqo, AppColors, or ThemeExtension.',
        );
      }
    });
  });
}

