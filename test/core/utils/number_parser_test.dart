import 'package:flutter_test/flutter_test.dart';
import 'package:ledger_grith/core/utils/number_parser.dart';

void main() {
  group('NumberParser.tryParseDouble', () {
    test('parses int', () {
      expect(NumberParser.tryParseDouble(42), 42.0);
    });

    test('parses double', () {
      expect(NumberParser.tryParseDouble(3.14), 3.14);
    });

    test('parses string number', () {
      expect(NumberParser.tryParseDouble('123.45'), 123.45);
    });

    test('parses negative string', () {
      expect(NumberParser.tryParseDouble('-50.5'), -50.5);
    });

    test('parses string with currency symbol', () {
      expect(NumberParser.tryParseDouble('\$1,234.56'), 1234.56);
    });

    test('parses string with euro symbol', () {
      expect(NumberParser.tryParseDouble('€99.99'), 99.99);
    });

    test('parses parenthesized negative', () {
      expect(NumberParser.tryParseDouble('(100)'), -100.0);
    });

    test('returns null for null', () {
      expect(NumberParser.tryParseDouble(null), isNull);
    });

    test('returns null for empty string', () {
      expect(NumberParser.tryParseDouble(''), isNull);
    });

    test('returns null for whitespace', () {
      expect(NumberParser.tryParseDouble('   '), isNull);
    });

    test('returns null for non-numeric string', () {
      expect(NumberParser.tryParseDouble('abc'), isNull);
    });
  });

  group('NumberParser.tryParseDate', () {
    test('parses ISO 8601 string', () {
      final date = NumberParser.tryParseDate('2024-01-15');
      expect(date, isNotNull);
      expect(date!.year, 2024);
      expect(date.month, 1);
      expect(date.day, 15);
    });

    test('parses ISO 8601 with time', () {
      final date = NumberParser.tryParseDate('2024-03-20T14:30:00.000');
      expect(date, isNotNull);
      expect(date!.year, 2024);
      expect(date.month, 3);
      expect(date.day, 20);
    });

    test('parses DateTime directly', () {
      final input = DateTime(2024, 6, 15);
      final result = NumberParser.tryParseDate(input);
      expect(result, input);
    });

    test('parses millisecondsSinceEpoch', () {
      final epoch = DateTime(2024, 1, 1).millisecondsSinceEpoch;
      final result = NumberParser.tryParseDate(epoch);
      expect(result, isNotNull);
      expect(result!.year, 2024);
    });

    test('returns null for null', () {
      expect(NumberParser.tryParseDate(null), isNull);
    });

    test('returns null for empty string', () {
      expect(NumberParser.tryParseDate(''), isNull);
    });

    test('returns null for invalid string', () {
      expect(NumberParser.tryParseDate('not-a-date'), isNull);
    });
  });

  group('NumberParser.formatCurrency', () {
    test('formats positive value', () {
      expect(NumberParser.formatCurrency(1234.56), '\$1,234.56');
    });

    test('formats negative value', () {
      expect(NumberParser.formatCurrency(-99.9), '-\$99.90');
    });

    test('formats zero', () {
      expect(NumberParser.formatCurrency(0), '\$0.00');
    });

    test('formats large value with commas', () {
      expect(NumberParser.formatCurrency(1000000), '\$1,000,000.00');
    });

    test('uses custom symbol', () {
      expect(
          NumberParser.formatCurrency(50, symbol: '£'), '£50.00');
    });
  });

  group('NumberParser.tryParseInt', () {
    test('parses int', () {
      expect(NumberParser.tryParseInt(42), 42);
    });

    test('parses double truncated', () {
      expect(NumberParser.tryParseInt(3.7), 3);
    });

    test('parses string', () {
      expect(NumberParser.tryParseInt('123'), 123);
    });

    test('parses string with commas', () {
      expect(NumberParser.tryParseInt('1,234'), 1234);
    });

    test('returns null for null', () {
      expect(NumberParser.tryParseInt(null), isNull);
    });

    test('returns null for non-numeric', () {
      expect(NumberParser.tryParseInt('abc'), isNull);
    });
  });
}
