import 'package:discrete_math_solver/ui/utils/shorten_name.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('short names are unchanged', () {
    expect(shortenName('Modus ponens'), 'Modus ponens');
    expect(shortenName('a' * 100), 'a' * 100);
  });

  test('long names are cut with three plain periods', () {
    expect(shortenName('a' * 101), '${'a' * 100}...');
    // Trailing space before the cut is dropped.
    expect(shortenName('abc def', maxLength: 4), 'abc...');
  });

  test('emoji are never split', () {
    expect(shortenName('👍🏽👍🏽👍🏽', maxLength: 2), '👍🏽👍🏽...');
  });
}
