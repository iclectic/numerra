/// Safe number parsing utilities that never throw on bad input.
class NumberParser {
  NumberParser._();

  /// Parse a dynamic value to double, returning null on failure.
  static double? tryParseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is num) return value.toDouble();
    if (value is String) {
      if (value.trim().isEmpty) return null;
      // Remove currency symbols and commas
      final cleaned = value
          .replaceAll(RegExp(r'[£$€¥₹,\s]'), '')
          .replaceAll(RegExp(r'\((.+)\)'), '-\$1'); // (100) -> -100
      return double.tryParse(cleaned);
    }
    return null;
  }

  /// Parse to int, returning null on failure.
  static int? tryParseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      if (value.trim().isEmpty) return null;
      final cleaned = value.replaceAll(RegExp(r'[,\s]'), '');
      return int.tryParse(cleaned);
    }
    return null;
  }

  /// Parse a date from dynamic value, returns null on failure.
  static DateTime? tryParseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) {
      if (value.trim().isEmpty) return null;
      return DateTime.tryParse(value);
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return null;
  }

  /// Format a double as currency string.
  static String formatCurrency(double value, {String symbol = '\$'}) {
    final isNegative = value < 0;
    final abs = value.abs();
    final parts = abs.toStringAsFixed(2).split('.');
    final intPart = parts[0];
    final decPart = parts[1];

    // Add thousand separators
    final buffer = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(intPart[i]);
    }

    final formatted = '$symbol${buffer.toString()}.$decPart';
    return isNegative ? '-$formatted' : formatted;
  }
}
