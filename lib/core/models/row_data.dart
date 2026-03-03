import 'dart:convert';
import 'package:equatable/equatable.dart';

class RowData extends Equatable {
  final String id;
  final String ledgerId;
  final Map<String, dynamic> cellValues;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int sortOrder;

  const RowData({
    required this.id,
    required this.ledgerId,
    required this.cellValues,
    required this.createdAt,
    required this.updatedAt,
    this.sortOrder = 0,
  });

  RowData copyWith({
    String? id,
    String? ledgerId,
    Map<String, dynamic>? cellValues,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? sortOrder,
  }) {
    return RowData(
      id: id ?? this.id,
      ledgerId: ledgerId ?? this.ledgerId,
      cellValues: cellValues ?? Map<String, dynamic>.from(this.cellValues),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  dynamic getCellValue(String columnId) => cellValues[columnId];

  RowData setCellValue(String columnId, dynamic value) {
    final newValues = Map<String, dynamic>.from(cellValues);
    newValues[columnId] = value;
    return copyWith(cellValues: newValues, updatedAt: DateTime.now());
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ledgerId': ledgerId,
      'cellValues': cellValues,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'sortOrder': sortOrder,
    };
  }

  factory RowData.fromJson(Map<String, dynamic> json) {
    return RowData(
      id: json['id'] as String,
      ledgerId: json['ledgerId'] as String,
      cellValues: (json['cellValues'] as Map<String, dynamic>?) ?? {},
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      sortOrder: json['sortOrder'] as int? ?? 0,
    );
  }

  String cellValuesToJsonString() => jsonEncode(cellValues);

  static Map<String, dynamic> cellValuesFromJsonString(String jsonString) {
    final decoded = jsonDecode(jsonString);
    if (decoded is Map<String, dynamic>) return decoded;
    return {};
  }

  @override
  List<Object?> get props => [id, ledgerId, cellValues, createdAt, updatedAt, sortOrder];
}
