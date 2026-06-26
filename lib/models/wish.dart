/// Definición de los campos y tipos de la tabla de deseos (wishlist).
class WishFields {
  static const List<String> values = [
    id,
    title,
    price,
    note,
    createdTime,
  ];

  static const String tableName = 'wishes';

  static const String idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
  static const String textType = 'TEXT NOT NULL';
  static const String textNullable = 'TEXT';
  static const String realType = 'REAL NOT NULL';

  static const String id = '_id';
  static const String title = 'title';
  static const String price = 'price';
  static const String note = 'note';
  static const String createdTime = 'created_time';
}

/// Modelo que representa un deseo / compra futura planeada.
///
/// A diferencia de un gasto real, un deseo es hipotético: no afecta los
/// balances ni los totales del mes y puede eliminarse libremente.
class WishModel {
  int? id;
  final String title;
  final double price;
  final String? note;
  final DateTime createdTime;

  WishModel({
    this.id,
    required this.title,
    required this.price,
    this.note,
    required this.createdTime,
  });

  /// Convierte el modelo a un mapa para guardarlo en SQLite.
  Map<String, Object?> toJson() => {
        WishFields.id: id,
        WishFields.title: title,
        WishFields.price: price,
        WishFields.note: note,
        WishFields.createdTime: createdTime.toIso8601String(),
      };

  /// Crea un modelo a partir de un mapa leído de SQLite.
  factory WishModel.fromJson(Map<String, Object?> json) => WishModel(
        id: json[WishFields.id] as int?,
        title: json[WishFields.title] as String,
        price: (json[WishFields.price] as num).toDouble(),
        note: json[WishFields.note] as String?,
        createdTime: DateTime.parse(json[WishFields.createdTime] as String),
      );

  /// Devuelve una copia del modelo con los campos indicados modificados.
  WishModel copy({
    int? id,
    String? title,
    double? price,
    String? note,
    DateTime? createdTime,
  }) =>
      WishModel(
        id: id ?? this.id,
        title: title ?? this.title,
        price: price ?? this.price,
        note: note ?? this.note,
        createdTime: createdTime ?? this.createdTime,
      );
}
