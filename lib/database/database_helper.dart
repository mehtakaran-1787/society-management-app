import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/user_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;
  static Future<void>? _adminSchemaFuture;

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
      version: 8,
      onCreate: _createDB,
      onUpgrade: (db, _, __) async {
        await _createSessionTable(db);
        await _createUsersTableIfMissing(db);
        await _createAdminTables(db);
        await _ensureAdminSchema(db);
      },
      onOpen: (db) async {
        await _createSessionTable(db);
        await _createUsersTableIfMissing(db);
        await _createAdminTables(db);
        await _ensureAdminSchema(db);
      },
    );
  }

  Future<void> _createDB(Database db, int version) async {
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
        memberCount INTEGER NOT NULL DEFAULT 1,

        employeeId TEXT
      )
    ''');
    await _createSessionTable(db);
    await _createAdminTables(db);
    await _ensureAdminSchema(db);
  }

  Future<void> _createSessionTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_session(
        id INTEGER PRIMARY KEY CHECK (id = 1),
        userId INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _createUsersTableIfMissing(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS users(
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
        memberCount INTEGER NOT NULL DEFAULT 1,
        employeeId TEXT
      )
    ''');
  }

  Future<void> _createAdminTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS complaints(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        societyName TEXT NOT NULL,
        residentName TEXT NOT NULL,
        flatNo TEXT NOT NULL,
        wing TEXT,
        title TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'Other',
        details TEXT NOT NULL,
        imagePath TEXT,
        status TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS maintenance_records(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        societyName TEXT NOT NULL,
        residentName TEXT NOT NULL,
        flatNo TEXT NOT NULL,
        month TEXT NOT NULL,
        amount REAL NOT NULL,
        status TEXT NOT NULL,
        paidAt TEXT,
        createdAt TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS notices(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        societyName TEXT NOT NULL,
        title TEXT NOT NULL,
        details TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS events(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        societyName TEXT NOT NULL,
        title TEXT NOT NULL,
        eventDate TEXT NOT NULL,
        location TEXT NOT NULL,
        details TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS visitors(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        societyName TEXT NOT NULL,
        visitorName TEXT NOT NULL,
        mobile TEXT NOT NULL,
        flatNo TEXT NOT NULL,
        memberCount INTEGER NOT NULL DEFAULT 1,
        purpose TEXT NOT NULL,
        status TEXT NOT NULL,
        checkedOutAt TEXT,
        createdAt TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS activity_notifications(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        societyName TEXT NOT NULL,
        title TEXT NOT NULL,
        message TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        isRead INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<void> _ensureAdminSchema(Database db) async {
    await _ensureUsersSchema(db);
    await _ensureColumns(db, 'complaints', {
      'societyName': "TEXT NOT NULL DEFAULT ''",
      'residentName': "TEXT NOT NULL DEFAULT ''",
      'flatNo': "TEXT NOT NULL DEFAULT ''",
      'wing': 'TEXT',
      'title': "TEXT NOT NULL DEFAULT ''",
      'category': "TEXT NOT NULL DEFAULT 'Other'",
      'details': "TEXT NOT NULL DEFAULT ''",
      'imagePath': 'TEXT',
      'status': "TEXT NOT NULL DEFAULT 'Open'",
      'createdAt': "TEXT NOT NULL DEFAULT ''",
    });
    await _ensureColumns(db, 'maintenance_records', {
      'societyName': "TEXT NOT NULL DEFAULT ''",
      'residentName': "TEXT NOT NULL DEFAULT ''",
      'flatNo': "TEXT NOT NULL DEFAULT ''",
      'month': "TEXT NOT NULL DEFAULT ''",
      'amount': 'REAL NOT NULL DEFAULT 0',
      'status': "TEXT NOT NULL DEFAULT 'Pending'",
      'paidAt': 'TEXT',
      'createdAt': "TEXT NOT NULL DEFAULT ''",
    });
    await _ensureColumns(db, 'notices', {
      'societyName': "TEXT NOT NULL DEFAULT ''",
      'title': "TEXT NOT NULL DEFAULT ''",
      'details': "TEXT NOT NULL DEFAULT ''",
      'createdAt': "TEXT NOT NULL DEFAULT ''",
    });
    await _ensureColumns(db, 'events', {
      'societyName': "TEXT NOT NULL DEFAULT ''",
      'title': "TEXT NOT NULL DEFAULT ''",
      'eventDate': "TEXT NOT NULL DEFAULT ''",
      'location': "TEXT NOT NULL DEFAULT ''",
      'details': "TEXT NOT NULL DEFAULT ''",
      'createdAt': "TEXT NOT NULL DEFAULT ''",
    });
    await _ensureColumns(db, 'visitors', {
      'societyName': "TEXT NOT NULL DEFAULT ''",
      'visitorName': "TEXT NOT NULL DEFAULT ''",
      'mobile': "TEXT NOT NULL DEFAULT ''",
      'flatNo': "TEXT NOT NULL DEFAULT ''",
      'memberCount': 'INTEGER NOT NULL DEFAULT 1',
      'purpose': "TEXT NOT NULL DEFAULT ''",
      'status': "TEXT NOT NULL DEFAULT 'Expected'",
      'checkedOutAt': 'TEXT',
      'createdAt': "TEXT NOT NULL DEFAULT ''",
    });
    await db.update(
      'maintenance_records',
      {'amount': 2500.0},
      where: 'CAST(amount AS REAL) = ?',
      whereArgs: [5000],
    );
  }

  Future<void> _ensureUsersSchema(Database db) async {
    await _createUsersTableIfMissing(db);
    await _ensureColumns(db, 'users', {
      'societyName': 'TEXT',
      'secretaryId': 'TEXT',
      'flatNo': 'TEXT',
      'wing': 'TEXT',
      'memberCount': 'INTEGER NOT NULL DEFAULT 1',
      'employeeId': 'TEXT',
      'profileImagePath': 'TEXT',
    });
  }

  Future<void> ensureAdminSchema() async {
    final db = await database;
    final pending = _adminSchemaFuture;
    if (pending != null) {
      await pending;
      return;
    }

    final schemaReady = () async {
      await _createUsersTableIfMissing(db);
      await _createAdminTables(db);
      await _ensureAdminSchema(db);
    }();
    _adminSchemaFuture = schemaReady;

    try {
      await schemaReady;
    } finally {
      if (identical(_adminSchemaFuture, schemaReady)) {
        _adminSchemaFuture = null;
      }
    }
  }

  Future<void> _ensureColumns(
    Database db,
    String table,
    Map<String, String> requiredColumns,
  ) async {
    final tableInfo = await db.rawQuery('PRAGMA table_info($table)');
    final existingColumns = tableInfo
        .map((column) => column['name'] as String)
        .toSet();

    for (final entry in requiredColumns.entries) {
      if (!existingColumns.contains(entry.key)) {
        await db.execute(
          'ALTER TABLE $table ADD COLUMN ${entry.key} ${entry.value}',
        );
      }
    }
  }

  // ===========================
  // INSERT USER
  // ===========================

  Future<int> insertUser(Map<String, dynamic> user) async {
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

  Future<List<Map<String, dynamic>>> getUserByEmail(String email) async {
    final db = await database;

    return await db.query('users', where: 'email = ?', whereArgs: [email]);
  }

  Future<int> updatePasswordByEmail(String email, String password) async {
    final db = await database;

    return db.update(
      'users',
      {'password': password},
      where: 'email = ?',
      whereArgs: [email],
    );
  }

  Future<void> saveSession(int userId) async {
    final db = await database;

    await db.insert('app_session', {
      'id': 1,
      'userId': userId,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int?> getSessionUserId() async {
    final db = await database;
    final rows = await db.query(
      'app_session',
      columns: ['userId'],
      where: 'id = ?',
      whereArgs: [1],
    );

    if (rows.isEmpty) {
      return null;
    }
    return rows.first['userId'] as int;
  }

  Future<void> clearSession() async {
    final db = await database;
    await db.delete('app_session', where: 'id = ?', whereArgs: [1]);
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
      where: 'email = ? AND password = ? AND role = ?',
      whereArgs: [email, password, role],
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

    final result = await db.query('users', where: 'id = ?', whereArgs: [id]);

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

    return result.map((e) => UserModel.fromMap(e)).toList();
  }

  Future<List<Map<String, dynamic>>> getUsersByRoleAndSociety(
    String role,
    String societyName,
  ) async {
    await ensureAdminSchema();
    final db = await database;
    return db.query(
      'users',
      where: 'role = ? AND societyName = ?',
      whereArgs: [role, societyName],
      orderBy: 'name COLLATE NOCASE',
    );
  }

  Future<void> insertResidentsIfMissing(
    String societyName,
    List<Map<String, dynamic>> residents,
  ) async {
    await ensureAdminSchema();
    final db = await database;
    await db.transaction((transaction) async {
      for (final resident in residents) {
        final existingResident = await transaction.query(
          'users',
          columns: ['id', 'password'],
          where: 'email IN (?, ?) AND role = ? AND societyName = ?',
          whereArgs: [
            resident['email'],
            resident['legacyEmail'],
            'Resident',
            societyName,
          ],
          limit: 1,
        );

        final values = Map<String, dynamic>.from(resident)
          ..remove('legacyEmail')
          ..remove('password');
        values.addAll({'role': 'Resident', 'societyName': societyName});
        if (existingResident.isEmpty) {
          values['password'] = resident['password'];
          await transaction.insert('users', values);
        } else {
          values['password'] = existingResident.first['password'];
          await transaction.update(
            'users',
            values,
            where: 'id = ?',
            whereArgs: [existingResident.first['id']],
          );
        }
      }
    });
  }

  Future<int> insertAdminRecord(
    String table,
    Map<String, dynamic> values,
  ) async {
    await ensureAdminSchema();
    final db = await database;
    if (table == 'complaints') {
      await _ensureColumns(db, 'complaints', {
        'wing': 'TEXT',
        'category': "TEXT NOT NULL DEFAULT 'Other'",
        'imagePath': 'TEXT',
      });
    }
    return db.insert(table, values);
  }

  Future<void> insertMaintenanceRecordsIfMissing(
    String societyName,
    String month,
    List<Map<String, dynamic>> records,
  ) async {
    await ensureAdminSchema();
    final db = await database;
    await db.transaction((transaction) async {
      for (final record in records) {
        final existingRecords = await transaction.query(
          'maintenance_records',
          columns: ['id', 'status', 'paidAt'],
          where:
              'societyName = ? AND month = ? AND residentName = ? AND flatNo = ?',
          whereArgs: [
            societyName,
            month,
            record['residentName'],
            record['flatNo'],
          ],
          limit: 1,
        );
        if (existingRecords.isNotEmpty) {
          final existing = existingRecords.first;
          if ('${existing['status']}'.toLowerCase() == 'paid' &&
              existing['paidAt'] == null) {
            await transaction.update(
              'maintenance_records',
              {'paidAt': record['paidAt'] ?? DateTime.now().toIso8601String()},
              where: 'id = ?',
              whereArgs: [existing['id']],
            );
          }
          continue;
        }

        await transaction.insert('maintenance_records', {
          ...record,
          'societyName': societyName,
          'month': month,
          if ('${record['status'] ?? ''}'.toLowerCase() == 'paid')
            'paidAt': record['paidAt'] ?? DateTime.now().toIso8601String(),
          'createdAt': DateTime.now().toIso8601String(),
        });
      }
    });
  }

  Future<void> upsertPaidMaintenanceRecords(
    String societyName,
    List<Map<String, dynamic>> records,
  ) async {
    await ensureAdminSchema();
    final db = await database;
    await db.transaction((transaction) async {
      for (final record in records) {
        final where =
            'societyName = ? AND month = ? AND residentName = ? AND flatNo = ?';
        final whereArgs = [
          societyName,
          record['month'],
          record['residentName'],
          record['flatNo'],
        ];
        final updated = await transaction.update(
          'maintenance_records',
          {'status': 'Paid', 'paidAt': record['paidAt']},
          where: where,
          whereArgs: whereArgs,
        );
        if (updated > 0) continue;

        await transaction.insert('maintenance_records', {
          ...record,
          'societyName': societyName,
          'status': 'Paid',
          'createdAt': DateTime.now().toIso8601String(),
        });
      }
    });
  }

  Future<List<Map<String, dynamic>>> getAdminRecords(
    String table,
    String societyName,
  ) async {
    await ensureAdminSchema();
    final db = await database;
    return db.query(
      table,
      where: 'societyName = ?',
      whereArgs: [societyName],
      orderBy: 'id DESC',
    );
  }

  Future<void> insertActivityNotification({
    required String societyName,
    required String title,
    required String message,
  }) async {
    await ensureAdminSchema();
    final db = await database;
    await db.insert('activity_notifications', {
      'societyName': societyName,
      'title': title,
      'message': message,
      'createdAt': DateTime.now().toIso8601String(),
      'isRead': 0,
    });
  }

  Future<void> _deleteExpiredActivityNotifications(
    DatabaseExecutor db,
    String societyName,
  ) async {
    final expirationThreshold = DateTime.now()
        .subtract(const Duration(hours: 24))
        .toIso8601String();
    await db.delete(
      'activity_notifications',
      where: 'societyName = ? AND createdAt <= ?',
      whereArgs: [societyName, expirationThreshold],
    );
  }

  Future<List<Map<String, dynamic>>> getActivityNotifications(
    String societyName,
  ) async {
    await ensureAdminSchema();
    final db = await database;
    await _deleteExpiredActivityNotifications(db, societyName);
    return db.query(
      'activity_notifications',
      where: 'societyName = ?',
      whereArgs: [societyName],
      orderBy: 'createdAt DESC, id DESC',
    );
  }

  Future<int> deleteActivityNotification(int id, String societyName) async {
    await ensureAdminSchema();
    final db = await database;
    return db.delete(
      'activity_notifications',
      where: 'id = ? AND societyName = ?',
      whereArgs: [id, societyName],
    );
  }

  Future<int> deleteAllActivityNotifications(String societyName) async {
    await ensureAdminSchema();
    final db = await database;
    return db.delete(
      'activity_notifications',
      where: 'societyName = ?',
      whereArgs: [societyName],
    );
  }

  Future<int> getUnreadActivityNotificationCount(String societyName) async {
    await ensureAdminSchema();
    final db = await database;
    await _deleteExpiredActivityNotifications(db, societyName);
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM activity_notifications '
      'WHERE societyName = ? AND isRead = 0',
      [societyName],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> markActivityNotificationsRead(String societyName) async {
    await ensureAdminSchema();
    final db = await database;
    await db.update(
      'activity_notifications',
      {'isRead': 1},
      where: 'societyName = ? AND isRead = 0',
      whereArgs: [societyName],
    );
  }

  Future<int> updateAdminRecord(
    String table,
    Map<String, dynamic> values,
    int id,
    String societyName,
  ) async {
    await ensureAdminSchema();
    final db = await database;
    return db.update(
      table,
      values,
      where: 'id = ? AND societyName = ?',
      whereArgs: [id, societyName],
    );
  }

  Future<int> deleteAdminRecord(
    String table,
    int id,
    String societyName,
  ) async {
    await ensureAdminSchema();
    final db = await database;
    return db.delete(
      table,
      where: 'id = ? AND societyName = ?',
      whereArgs: [id, societyName],
    );
  }

  // ===========================
  // UPDATE USER
  // ===========================

  Future<int> updateUser(UserModel user) async {
    final db = await database;
    await _ensureUsersSchema(db);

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

    return await db.delete('users', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteResident(int id, String societyName) async {
    final db = await database;
    return db.delete(
      'users',
      where: 'id = ? AND role = ? AND societyName = ?',
      whereArgs: [id, 'Resident', societyName],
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
