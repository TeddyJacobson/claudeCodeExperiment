import 'package:discrete_math_solver/logic/lexer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('findConstants', () {
    test('finds every spelling of True/False with offsets', () {
      expect(findConstants('T & p1 | F -> true'), [
        (start: 0, end: 1, value: true),
        (start: 9, end: 10, value: false),
        (start: 14, end: 18, value: true),
      ]);
    });

    test('ignores variables that merely contain T/F or digits', () {
      expect(findConstants('t & f & Tq & p0'), isEmpty);
    });

    test('copes with input that would not parse', () {
      expect(findConstants('T # (F &'), [
        (start: 0, end: 1, value: true),
        (start: 5, end: 6, value: false),
      ]);
    });
  });
}
