import 'package:crud/models/expense.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// Servicio de acceso a la base de datos local (SQLite).
///
/// Implementa el patrón Singleton: existe una única instancia
/// [ExpenseDatabase.instance] compartida en toda la aplicación, y una sola
/// conexión a la base de datos.
class ExpenseDatabase {
  // Constructor privado.
  ExpenseDatabase._internal();

  // Instancia única (Singleton).
  static final ExpenseDatabase instance = ExpenseDatabase._internal();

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
    final path = join(databasePath, 'expenses.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDatabase,
    );
  }

  /// Crea la tabla de gastos.
  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE ${ExpenseFields.tableName} (
        ${ExpenseFields.id} ${ExpenseFields.idType},
        ${ExpenseFields.title} ${ExpenseFields.textType},
        ${ExpenseFields.amount} ${ExpenseFields.realType},
        ${ExpenseFields.category} ${ExpenseFields.textType},
        ${ExpenseFields.createdTime} ${ExpenseFields.textType}
      )
    ''');
  }

  // ----------------------- Operaciones CRUD -----------------------

  /// CREATE: inserta un nuevo gasto y devuelve el modelo con su id.
  Future<ExpenseModel> create(ExpenseModel expense) async {
    final db = await instance.database;
    final id = await db.insert(ExpenseFields.tableName, expense.toJson());
    return expense.copy(id: id);
  }

  /// READ: lee un gasto por su id.
  Future<ExpenseModel> read(int id) async {
    final db = await instance.database;
    final maps = await db.query(
      ExpenseFields.tableName,
      columns: ExpenseFields.values,
      where: '${ExpenseFields.id} = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return ExpenseModel.fromJson(maps.first);
    } else {
      throw Exception('No se encontró el gasto con id $id');
    }
  }

  /// READ ALL: devuelve todos los gastos ordenados por fecha (más reciente primero).
  Future<List<ExpenseModel>> readAll() async {
    final db = await instance.database;
    const orderBy = '${ExpenseFields.createdTime} DESC';
    final result = await db.query(ExpenseFields.tableName, orderBy: orderBy);
    return result.map((json) => ExpenseModel.fromJson(json)).toList();
  }

  /// UPDATE: actualiza un gasto existente.
  Future<int> update(ExpenseModel expense) async {
    final db = await instance.database;
    return db.update(
      ExpenseFields.tableName,
      expense.toJson(),
      where: '${ExpenseFields.id} = ?',
      whereArgs: [expense.id],
    );
  }

  /// DELETE: elimina un gasto por su id.
  Future<int> delete(int id) async {
    final db = await instance.database;
    return await db.delete(
      ExpenseFields.tableName,
      where: '${ExpenseFields.id} = ?',
      whereArgs: [id],
    );
  }

  /// Cierra la conexión a la base de datos.
  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
