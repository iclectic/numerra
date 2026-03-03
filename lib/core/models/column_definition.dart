import 'dart:convert';
import 'package:equatable/equatable.dart';
import 'column_type.dart';

class ColumnDefinition extends Equatable {
  final String id;
  final String name;
  final ColumnType type;
  final bool isComputed;
  final String? formula;
  final String? defaultValue;
  final bool allowNull;
  final int sortOrder;
  final List<String> categoryOptions;

  const ColumnDefinition({
    required this.id,
    required this.name,
    required this.type,
    this.isComputed = false,
    this.formula,
    this.defaultValue,
    this.allowNull = true,
    this.sortOrder = 0,
    this.categoryOptions = const [],
  });

  ColumnDefinition copyWith({
    String? id,
    String? name,
    ColumnType? type,
    bool? isComputed,
    String? formula,
    String? defaultValue,
    bool? allowNull,
    int? sortOrder,
    List<String>? categoryOptions,
  }) {
    return ColumnDefinition(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      isComputed: isComputed ?? this.isComputed,
      formula: formula ?? this.formula,
      defaultValue: defaultValue ?? this.defaultValue,
      allowNull: allowNull ?? this.allowNull,
      sortOrder: sortOrder ?? this.sortOrder,
      categoryOptions: categoryOptions ?? this.categoryOptions,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type.name,
      'isComputed': isComputed,
      'formula': formula,
      'defaultValue': defaultValue,
      'allowNull': allowNull,
      'sortOrder': sortOrder,
      'categoryOptions': categoryOptions,
    };
  }

  factory ColumnDefinition.fromJson(Map<String, dynamic> json) {
    return ColumnDefinition(
      id: json['id'] as String,
      name: json['name'] as String,
      type: ColumnType.fromString(json['type'] as String),
      isComputed: json['isComputed'] as bool? ?? false,
      formula: json['formula'] as String?,
      defaultValue: json['defaultValue'] as String?,
      allowNull: json['allowNull'] as bool? ?? true,
      sortOrder: json['sortOrder'] as int? ?? 0,
      categoryOptions: (json['categoryOptions'] as List<dynamic>?)
              ?.cast<String>() ??
          const [],
    );
  }

  String toJsonString() => jsonEncode(toJson());

  factory ColumnDefinition.fromJsonString(String jsonString) {
    return ColumnDefinition.fromJson(
      jsonDecode(jsonString) as Map<String, dynamic>,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        type,
        isComputed,
        formula,
        defaultValue,
        allowNull,
        sortOrder,
        categoryOptions,
      ];
}
