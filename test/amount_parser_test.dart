import 'package:flutter_test/flutter_test.dart';
import 'package:gen_z_personal_finance_tracker/utils/amount_parser.dart';

void main() {
  group('parseRupiahAmount (ERR-005 regression)', () {
    test('parses Indonesian thousands separator strings accurately', () {
      expect(parseRupiahAmount('75.000'), 75000.0);
      expect(parseRupiahAmount('1.500.000'), 1500000.0);
      expect(parseRupiahAmount('Rp 25.000,00'), 25000.0);
      expect(parseRupiahAmount('75.000,50'), 75000.5);
    });

    test('parses Indonesian shorthand formats accurately', () {
      expect(parseRupiahAmount('75k'), 75000.0);
      expect(parseRupiahAmount('1.5jt'), 1500000.0);
      expect(parseRupiahAmount('1,5 juta'), 1500000.0);
      expect(parseRupiahAmount('30rb'), 30000.0);
      expect(parseRupiahAmount('30ribu'), 30000.0);
    });

    test('parses numeric and US formatted values', () {
      expect(parseRupiahAmount(25000), 25000.0);
      expect(parseRupiahAmount(25000.5), 25000.5);
      expect(parseRupiahAmount('75,000'), 75000.0);
      expect(parseRupiahAmount('75,000.50'), 75000.5);
    });

    test('rejects negative, null, and non-numeric inputs cleanly', () {
      expect(parseRupiahAmount('-100'), 0.0);
      expect(parseRupiahAmount(-500), 0.0);
      expect(parseRupiahAmount(null), 0.0);
      expect(parseRupiahAmount('abc'), 0.0);
      expect(parseRupiahAmount(''), 0.0);
    });
  });
}
