enum ColumnType {
  text,
  number,
  currency,
  date,
  category;

  bool get isNumeric => this == number || this == currency;

  String get displayName {
    switch (this) {
      case ColumnType.text:
        return 'Text';
      case ColumnType.number:
        return 'Number';
      case ColumnType.currency:
        return 'Currency';
      case ColumnType.date:
        return 'Date';
      case ColumnType.category:
        return 'Category';
    }
  }

  static ColumnType fromString(String value) {
    return ColumnType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ColumnType.text,
    );
  }
}
