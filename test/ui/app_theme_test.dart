import 'package:discrete_math_solver/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('both themes use the bundled font and symbol fallback', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final style = theme.textTheme.bodyLarge!;
      expect(style.fontFamily, AppTheme.fontFamily);
      expect(style.fontFamilyFallback, [AppTheme.symbolFontFamily]);
    }
  });

  test('font files are bundled as assets (works offline)', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final file in [
      'NotoSansMongolian-Regular.ttf',
      'NotoSansMath-Regular.ttf',
    ]) {
      final font = await rootBundle.load('assets/fonts/$file');
      expect(font.lengthInBytes, greaterThan(0), reason: file);
    }
  });
}
