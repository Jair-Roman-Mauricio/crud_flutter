/// Definición de los campos y tipos de la tabla de gastos.
class ExpenseFields {
  static const List<String> values = [
    id,
    title,
    amount,
    category,
    createdTime,
  ];

  static const String tableName = 'expenses';

  static const String idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
  static const String textType = 'TEXT NOT NULL';
  static const String realType = 'REAL NOT NULL';

  static const String id = '_id';
  static const String title = 'title';
  static const String amount = 'amount';
  static const String category = 'category';
  static const String createdTime = 'created_time';
}

/// Modelo que representa un gasto / transacción.
class ExpenseModel {
  int? id;
  final String title;
  final double amount;
  final String category;
  final DateTime createdTime;

  ExpenseModel({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.createdTime,
  });

  /// Convierte el modelo a un mapa para guardarlo en SQLite.
  Map<String, Object?> toJson() => {
        ExpenseFields.id: id,
        ExpenseFields.title: title,
        ExpenseFields.amount: amount,
        ExpenseFields.category: category,
        ExpenseFields.createdTime: createdTime.toIso8601String(),
      };

  /// Crea un modelo a partir de un mapa leído de SQLite.
  factory ExpenseModel.fromJson(Map<String, Object?> json) => ExpenseModel(
        id: json[ExpenseFields.id] as int?,
        title: json[ExpenseFields.title] as String,
        amount: (json[ExpenseFields.amount] as num).toDouble(),
        category: json[ExpenseFields.category] as String,
        createdTime: DateTime.parse(json[ExpenseFields.createdTime] as String),
      );

  /// Devuelve una copia del modelo con los campos indicados modificados.
  ExpenseModel copy({
    int? id,
    String? title,
    double? amount,
    String? category,
    DateTime? createdTime,
  }) =>
      ExpenseModel(
        id: id ?? this.id,
        title: title ?? this.title,
        amount: amount ?? this.amount,
        category: category ?? this.category,
        createdTime: createdTime ?? this.createdTime,
      );
}

/// Catálogo de categorías disponibles para clasificar los gastos.
class ExpenseCategories {
  static const List<String> all = [
    'Comida',
    'Transporte',
    'Compras',
    'Ocio',
    'Salud',
    'Servicios',
    'Otros',
  ];
}
