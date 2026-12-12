import 'package:discrete_math_solver/ui/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('both themes use the bundled font', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      expect(theme.textTheme.bodyLarge?.fontFamily, AppTheme.fontFamily);
    }
  });

  test('font file is bundled as an asset (works offline)', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final font =
        await rootBundle.load('assets/fonts/NotoSansMongolian-Regular.ttf');
    expect(font.lengthInBytes, greaterThan(0));
  });
}
