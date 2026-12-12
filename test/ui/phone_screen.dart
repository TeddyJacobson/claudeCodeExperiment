import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Logical size of the user's phone (Samsung S21 Ultra, SM G998U).
const phoneSize = Size(384, 853);

/// Makes [tester] render at [phoneSize] for the rest of the test.
void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = phoneSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
