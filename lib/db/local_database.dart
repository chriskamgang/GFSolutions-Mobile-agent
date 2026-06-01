import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/operation_local.dart';
import '../models/client_local.dart';
import '../models/cash_session.dart';
import '../models/survey.dart';

class LocalDatabase {
  static final LocalDatabase _instance = LocalDatabase._internal();
  factory LocalDatabase() => _instance;
  LocalDatabase._internal();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'agent_terrain.db');

    return openDatabase(
      path,
      version: 4,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE clients ADD COLUMN signaturePath TEXT');
        }
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE operations ADD COLUMN latitude REAL');
          await db.execute('ALTER TABLE operations ADD COLUMN longitude REAL');
          await db.execute('ALTER TABLE clients ADD COLUMN latitude REAL');
          await db.execute('ALTER TABLE clients ADD COLUMN longitude REAL');
        }
        if (oldVersion < 4) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS surveys (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              templateId TEXT NOT NULL,
              templateTitle TEXT NOT NULL,
              clientId TEXT,
              clientName TEXT,
              answers TEXT,
              status TEXT DEFAULT 'PENDING',
              latitude REAL,
              longitude REAL,
              createdAt TEXT NOT NULL
            )
          ''');
        }
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE operations (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            uuid TEXT UNIQUE NOT NULL,
            type TEXT NOT NULL,
            amount REAL NOT NULL,
            clientId TEXT NOT NULL,
            clientName TEXT NOT NULL,
            accountId TEXT NOT NULL,
            accountNumber TEXT NOT NULL,
            description TEXT,
            signatureData TEXT,
            otpCode TEXT,
            status TEXT DEFAULT 'PENDING',
            serverReference TEXT,
            errorMessage TEXT,
            latitude REAL,
            longitude REAL,
            createdAt TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE clients (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            serverId TEXT,
            clientNumber TEXT,
            firstName TEXT NOT NULL,
            lastName TEXT NOT NULL,
            phone TEXT NOT NULL,
            city TEXT,
            region TEXT,
            address TEXT,
            idDocumentType TEXT,
            idDocumentNumber TEXT,
            photoPath TEXT,
            idDocumentPhotoPath TEXT,
            signaturePath TEXT,
            latitude REAL,
            longitude REAL,
            status TEXT DEFAULT 'PENDING',
            createdAt TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE cash_sessions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            openingBalance REAL NOT NULL,
            totalDeposits REAL DEFAULT 0,
            totalWithdrawals REAL DEFAULT 0,
            depositCount INTEGER DEFAULT 0,
            withdrawalCount INTEGER DEFAULT 0,
            status TEXT DEFAULT 'OPEN',
            openedAt TEXT NOT NULL,
            closedAt TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE surveys (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            templateId TEXT NOT NULL,
            templateTitle TEXT NOT NULL,
            clientId TEXT,
            clientName TEXT,
            answers TEXT,
            status TEXT DEFAULT 'PENDING',
            latitude REAL,
            longitude REAL,
            createdAt TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE cached_clients (
            id TEXT PRIMARY KEY,
            clientNumber TEXT,
            firstName TEXT,
            lastName TEXT,
            raisonSociale TEXT,
            phone TEXT,
            clientType TEXT,
            qrCode TEXT,
            accountId TEXT,
            accountNumber TEXT,
            accountBalance REAL DEFAULT 0,
            updatedAt TEXT
          )
        ''');
      },
    );
  }

  // ==================== OPERATIONS ====================

  Future<int> insertOperation(OperationLocal op) async {
    final db = await database;
    return db.insert('operations', op.toMap());
  }

  Future<List<OperationLocal>> getPendingOperations() async {
    final db = await database;
    final maps = await db.query('operations', where: 'status = ?', whereArgs: ['PENDING'], orderBy: 'createdAt ASC');
    return maps.map((m) => OperationLocal.fromMap(m)).toList();
  }

  Future<List<OperationLocal>> getTodayOperations() async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final maps = await db.query('operations', where: 'createdAt LIKE ?', whereArgs: ['$today%'], orderBy: 'createdAt DESC');
    return maps.map((m) => OperationLocal.fromMap(m)).toList();
  }

  Future<void> updateOperationStatus(int id, String status, {String? serverReference, String? errorMessage}) async {
    final db = await database;
    await db.update('operations', {
      'status': status,
      'serverReference': serverReference,
      'errorMessage': errorMessage,
    }, where: 'id = ?', whereArgs: [id]);
  }

  Future<Map<String, dynamic>> getTodaySummary() async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);

    final deposits = await db.rawQuery(
      "SELECT COUNT(*) as count, COALESCE(SUM(amount), 0) as total FROM operations WHERE type = 'DEPOSIT' AND createdAt LIKE ?",
      ['$today%'],
    );
    final withdrawals = await db.rawQuery(
      "SELECT COUNT(*) as count, COALESCE(SUM(amount), 0) as total FROM operations WHERE type = 'WITHDRAWAL' AND createdAt LIKE ?",
      ['$today%'],
    );
    final pending = await db.rawQuery(
      "SELECT COUNT(*) as count FROM operations WHERE status = 'PENDING' AND createdAt LIKE ?",
      ['$today%'],
    );

    return {
      'depositCount': deposits.first['count'] as int? ?? 0,
      'depositTotal': (deposits.first['total'] as num?)?.toDouble() ?? 0,
      'withdrawalCount': withdrawals.first['count'] as int? ?? 0,
      'withdrawalTotal': (withdrawals.first['total'] as num?)?.toDouble() ?? 0,
      'pendingCount': pending.first['count'] as int? ?? 0,
    };
  }

  // ==================== CLIENTS LOCAUX ====================

  Future<int> insertClient(ClientLocal client) async {
    final db = await database;
    return db.insert('clients', client.toMap());
  }

  Future<List<ClientLocal>> getPendingClients() async {
    final db = await database;
    final maps = await db.query('clients', where: 'status = ?', whereArgs: ['PENDING'], orderBy: 'createdAt DESC');
    return maps.map((m) => ClientLocal.fromMap(m)).toList();
  }

  Future<List<ClientLocal>> getAllLocalClients() async {
    final db = await database;
    final maps = await db.query('clients', orderBy: 'createdAt DESC');
    return maps.map((m) => ClientLocal.fromMap(m)).toList();
  }

  Future<int> getLocalClientCount({String? status}) async {
    final db = await database;
    if (status != null) {
      final result = await db.rawQuery('SELECT COUNT(*) as count FROM clients WHERE status = ?', [status]);
      return result.first['count'] as int? ?? 0;
    }
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM clients');
    return result.first['count'] as int? ?? 0;
  }

  Future<void> updateClientStatus(int id, String status, {String? serverId, String? clientNumber}) async {
    final db = await database;
    await db.update('clients', {
      'status': status,
      'serverId': serverId,
      'clientNumber': clientNumber,
    }, where: 'id = ?', whereArgs: [id]);
  }

  // ==================== CACHE CLIENTS (pour recherche offline) ====================

  Future<void> cacheClients(List<Map<String, dynamic>> clients) async {
    final db = await database;
    final batch = db.batch();
    for (final c in clients) {
      batch.insert('cached_clients', c, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, dynamic>>> searchCachedClients(String query) async {
    final db = await database;
    return db.query('cached_clients',
      where: 'firstName LIKE ? OR lastName LIKE ? OR phone LIKE ? OR clientNumber LIKE ? OR raisonSociale LIKE ?',
      whereArgs: ['%$query%', '%$query%', '%$query%', '%$query%', '%$query%'],
      limit: 20,
    );
  }

  Future<Map<String, dynamic>?> getCachedClientByQr(String qrCode) async {
    final db = await database;
    final results = await db.query('cached_clients', where: 'qrCode = ?', whereArgs: [qrCode], limit: 1);
    return results.isNotEmpty ? results.first : null;
  }

  Future<int> getCachedClientCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM cached_clients');
    return result.first['count'] as int? ?? 0;
  }

  // ==================== ENQUETES / SURVEYS ====================

  Future<int> insertSurvey(SurveyResponse survey) async {
    final db = await database;
    return db.insert('surveys', survey.toMap());
  }

  Future<List<SurveyResponse>> getPendingSurveys() async {
    final db = await database;
    final maps = await db.query('surveys', where: 'status = ?', whereArgs: ['PENDING'], orderBy: 'createdAt ASC');
    return maps.map((m) => SurveyResponse.fromMap(m)).toList();
  }

  Future<List<SurveyResponse>> getAllSurveys() async {
    final db = await database;
    final maps = await db.query('surveys', orderBy: 'createdAt DESC');
    return maps.map((m) => SurveyResponse.fromMap(m)).toList();
  }

  Future<void> updateSurveyStatus(int id, String status) async {
    final db = await database;
    await db.update('surveys', {'status': status}, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> getSurveyCount({String? status}) async {
    final db = await database;
    if (status != null) {
      final result = await db.rawQuery('SELECT COUNT(*) as count FROM surveys WHERE status = ?', [status]);
      return result.first['count'] as int? ?? 0;
    }
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM surveys');
    return result.first['count'] as int? ?? 0;
  }

  // ==================== SESSIONS DE CAISSE ====================

  Future<int> openCashSession(double openingBalance) async {
    final db = await database;
    return db.insert('cash_sessions', CashSession(openingBalance: openingBalance).toMap());
  }

  Future<CashSession?> getOpenSession() async {
    final db = await database;
    final maps = await db.query('cash_sessions', where: 'status = ?', whereArgs: ['OPEN'], limit: 1);
    return maps.isNotEmpty ? CashSession.fromMap(maps.first) : null;
  }

  Future<void> updateSessionTotals(int sessionId, String type, double amount) async {
    final db = await database;
    if (type == 'DEPOSIT') {
      await db.rawUpdate(
        'UPDATE cash_sessions SET totalDeposits = totalDeposits + ?, depositCount = depositCount + 1 WHERE id = ?',
        [amount, sessionId],
      );
    } else {
      await db.rawUpdate(
        'UPDATE cash_sessions SET totalWithdrawals = totalWithdrawals + ?, withdrawalCount = withdrawalCount + 1 WHERE id = ?',
        [amount, sessionId],
      );
    }
  }

  Future<void> closeCashSession(int sessionId) async {
    final db = await database;
    await db.update('cash_sessions', {
      'status': 'CLOSED',
      'closedAt': DateTime.now().toIso8601String(),
    }, where: 'id = ?', whereArgs: [sessionId]);
  }
}
