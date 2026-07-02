import 'package:flutter_test/flutter_test.dart';
import 'package:newsmartkitchen/core/utils/formatters.dart';

void main() {
  group('Formatters Test', () {
    test('formatWeight formats correctly', () {
      expect(formatWeight(50), '50.0g');
      expect(formatWeight(150), '150g');
      
      // Compact mode
      expect(formatWeight(1500, compact: true), '1.5kg');
      expect(formatWeight(500, compact: true), '500g');
    });

    test('fmtPct formats percentage clamping', () {
      expect(fmtPct(50), '50%');
      expect(fmtPct(150), '100%');
      expect(fmtPct(-10), '0%');
    });

    test('daysLabel returns correct string', () {
      expect(daysLabel(0), 'Today');
      expect(daysLabel(1), '1 day');
      expect(daysLabel(5), '5 days');
      expect(daysLabel(999), 'N/A');
    });

    test('hourLabel formats 12-hour AM/PM', () {
      expect(hourLabel(0), '12 AM');
      expect(hourLabel(9), '9 AM');
      expect(hourLabel(12), '12 PM');
      expect(hourLabel(15), '3 PM');
    });
  });
}
