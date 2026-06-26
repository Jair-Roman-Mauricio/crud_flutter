import 'package:crud/models/wish.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// Servicio de acceso a la base de datos local de la lista de deseos (SQLite).
///
/// Implementa el patrón Singleton: una única instancia
/// [WishDatabase.instance] y una sola conexión, en un archivo independiente
/// para mantener los deseos separados de los gastos reales.
class WishDatabase {
  // Constructor privado.
  WishDatabase._internal();

  // Instancia única (Singleton).
  static final WishDatabase instance = WishDatabase._internal();

  // Conexión a la base de datos (se crea una sola vez).
  static Database? _database;

  /// Devuelve la conexión, creándola la primera vez que se solicita.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Abre (o crea) el archivo de base de datos.
  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'wishlist.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDatabase,
    );
  }

  /// Crea la tabla de deseos.
  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${WishFields.tableName} (
        ${WishFields.id} ${WishFields.idType},
        ${WishFields.title} ${WishFields.textType},
        ${WishFields.price} ${WishFields.realType},
        ${WishFields.note} ${WishFields.textNullable},
        ${WishFields.createdTime} ${WishFields.textType}
      )
    ''');
  }

  // ----------------------- Operaciones CRUD -----------------------

  /// CREATE: inserta un nuevo deseo y devuelve el modelo con su id.
  Future<WishModel> create(WishModel wish) async {
    final db = await instance.database;
    final id = await db.insert(WishFields.tableName, wish.toJson());
    return wish.copy(id: id);
  }

  /// READ: lee un deseo por su id.
  Future<WishModel> read(int id) async {
    final db = await instance.database;
    final maps = await db.query(
      WishFields.tableName,
      columns: WishFields.values,
      where: '${WishFields.id} = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return WishModel.fromJson(maps.first);
    } else {
      throw Exception('No se encontró el deseo con id $id');
    }
  }

  /// READ ALL: devuelve todos los deseos ordenados por fecha (más reciente primero).
  Future<List<WishModel>> readAll() async {
    final db = await instance.database;
    const orderBy = '${WishFields.createdTime} DESC';
    final result = await db.query(WishFields.tableName, orderBy: orderBy);
    return result.map((json) => WishModel.fromJson(json)).toList();
  }

  /// UPDATE: actualiza un deseo existente.
  Future<int> update(WishModel wish) async {
    final db = await instance.database;
    return db.update(
      WishFields.tableName,
      wish.toJson(),
      where: '${WishFields.id} = ?',
      whereArgs: [wish.id],
    );
  }

  /// DELETE: elimina un deseo por su id.
  ///
  /// Es seguro borrar deseos: son compras hipotéticas que no afectan los
  /// balances reales del usuario.
  Future<int> delete(int id) async {
    final db = await instance.database;
    return await db.delete(
      WishFields.tableName,
      where: '${WishFields.id} = ?',
      whereArgs: [id],
    );
  }

  /// Cierra la conexión a la base de datos.
  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
