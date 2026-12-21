import 'package:discrete_math_solver/ui/utils/last_edited.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 20, 15);
  String ago(Duration d) => formatLastEdited(now.subtract(d), now: now);

  test('recent edits read relative to now', () {
    expect(ago(const Duration(seconds: 20)), 'Just now');
    expect(ago(const Duration(minutes: 5)), '5 min ago');
    expect(ago(const Duration(hours: 3)), '3 h ago');
    expect(ago(const Duration(days: 1, hours: 2)), 'Yesterday');
    expect(ago(const Duration(days: 4)), '4 days ago');
  });

  test('older than a week shows the date', () {
    expect(formatLastEdited(DateTime(2026, 3, 7), now: now), 'Mar 7, 2026');
  });
}
