import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/user_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('society.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();

    final path = join(dbPath, filePath);

    return await openDatabase(
  path,
  version: 2,
  onCreate: _createDB,
  onUpgrade: (db, oldVersion, newVersion) async {
    // Future database upgrades can be handled here.
  },
);
  }

  Future<void> _createDB(
    Database db,
    int version,
  ) async {
    await db.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,

        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        mobile TEXT NOT NULL,
        password TEXT NOT NULL,
        role TEXT NOT NULL,

        societyName TEXT,
        secretaryId TEXT,

        flatNo TEXT,
        wing TEXT,

        employeeId TEXT
      )
    ''');
  }

  // ===========================
  // INSERT USER
  // ===========================

  Future<int> insertUser(
      Map<String, dynamic> user) async {
    final db = await database;

    return await db.insert(
      'users',
      user,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ===========================
  // CHECK EMAIL
  // ===========================

  Future<List<Map<String, dynamic>>> getUserByEmail(
      String email) async {
    final db = await database;

    return await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
    );
  }

  // ===========================
  // LOGIN
  // ===========================

  Future<UserModel?> getLoginUser(
    String email,
    String password,
    String role,
  ) async {
    final db = await database;

    final result = await db.query(
      'users',
      where:
          'email = ? AND password = ? AND role = ?',
      whereArgs: [
        email,
        password,
        role,
      ],
    );

    if (result.isNotEmpty) {
      return UserModel.fromMap(result.first);
    }

    return null;
  }

  // ===========================
  // GET USER BY ID
  // ===========================

  Future<UserModel?> getUserById(int id) async {
    final db = await database;

    final result = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (result.isNotEmpty) {
      return UserModel.fromMap(result.first);
    }

    return null;
  }

  // ===========================
  // GET ALL USERS
  // ===========================

  Future<List<UserModel>> getAllUsers() async {
    final db = await database;

    final result = await db.query('users');

    return result
        .map((e) => UserModel.fromMap(e))
        .toList();
  }

  // ===========================
  // UPDATE USER
  // ===========================

  Future<int> updateUser(UserModel user) async {
    final db = await database;

    return await db.update(
      'users',
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  // ===========================
  // DELETE USER
  // ===========================

  Future<int> deleteUser(int id) async {
    final db = await database;

    return await db.delete(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ===========================
  // CLOSE DATABASE
  // ===========================

  Future<void> close() async {
    final db = await database;

    db.close();
  }
}