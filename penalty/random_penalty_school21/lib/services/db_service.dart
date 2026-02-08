// lib/services/db_service.dart
import 'dart:async';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../models/user.dart';
import '../models/penalty.dart';

class DBService {
  static final DBService _instance = DBService._internal();
  factory DBService() => _instance;
  DBService._internal();

  Database? _db;
  final _uuid = const Uuid();

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB('roulette_penalties.db');
    return _db!;
  }

  Future<Database> _initDB(String fileName) async {
    Directory docs = await getApplicationDocumentsDirectory();
    final path = join(docs.path, fileName);
    return await openDatabase(
      path,
      version: 2, // ← было 1
      onCreate: _onCreate,
      onUpgrade: (db, oldV, newV) async {
        if (oldV < 2) {
          await db.execute('''
        CREATE TABLE IF NOT EXISTS history(
          id TEXT PRIMARY KEY,
          user_id TEXT,
          penalty_id TEXT,
          timestamp TEXT
        );
      ''');
        }
      },
    );
  }

  FutureOr<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users(
        id TEXT PRIMARY KEY,
        nickname TEXT UNIQUE,
        gender TEXT
      );
    ''');

    await db.execute('''
      CREATE TABLE penalties(
        id TEXT PRIMARY KEY,
        text TEXT,
        gender_restriction TEXT
      );
    ''');

    await db.execute('''
      CREATE TABLE history(
        id TEXT PRIMARY KEY,
        user_id TEXT,
        penalty_id TEXT,
        timestamp TEXT
      );
    ''');
  }

  Future<void> insertOrReplaceUser(User user) async {
    final db = await database;
    await db.insert(
      'users',
      user.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removeUser(String id) async {
    final db = await database;
    await db.delete('users', where: 'id = ?', whereArgs: [id]);
  }

  Future<User?> getUserByNickname(String nickname) async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'LOWER(nickname) = ?',
      whereArgs: [nickname.toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return User.fromMap(rows.first);
  }

  Future<List<User>> getAllUsers() async {
    final db = await database;
    final rows = await db.query('users');
    return rows.map((r) => User.fromMap(r)).toList();
  }

  // Penalties CRUD
  Future<void> insertOrReplacePenalty(Penalty p) async {
    final db = await database;
    await db.insert(
      'penalties',
      p.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removePenalty(String id) async {
    final db = await database;
    await db.delete('penalties', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Penalty>> getAllPenalties() async {
    final db = await database;
    final rows = await db.query('penalties');
    return rows.map((r) => Penalty.fromMap(r)).toList();
  }

  Future<Penalty?> getRandomPenalty({String? userGender}) async {
    final db = await database;

    String whereClause = "1=1";
    if (userGender == 'male') {
      whereClause =
          "(gender_restriction IS NULL OR gender_restriction = 'none' OR gender_restriction = 'male_only')";
    } else if (userGender == 'female') {
      whereClause =
          "(gender_restriction IS NULL OR gender_restriction = 'none' OR gender_restriction = 'female_only')";
    } else {
      whereClause =
          "(gender_restriction IS NULL OR gender_restriction = 'none')";
    }

    final rows = await db.rawQuery(
      "SELECT * FROM penalties WHERE $whereClause ORDER BY RANDOM() LIMIT 1",
    );
    if (rows.isEmpty) return null;
    return Penalty.fromMap(rows.first);
  }

  // HISTORY
  Future<void> addHistoryEntry({
    required User user,
    required Penalty penalty,
  }) async {
    final db = await database;
    await db.insert('history', {
      'id': _uuid.v4(),
      'user_id': user.id,
      'penalty_id': penalty.id,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getAllHistory() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT h.id, h.timestamp,
             u.id AS user_id, u.nickname AS user_nickname, u.gender AS user_gender,
             p.id AS penalty_id, p.text AS penalty_text, p.gender_restriction AS penalty_restriction
      FROM history h
      LEFT JOIN users u ON u.id = h.user_id
      LEFT JOIN penalties p ON p.id = h.penalty_id
      ORDER BY h.timestamp DESC;
    ''');
  }

  Future<void> clearHistory() async {
    final db = await database;
    await db.delete('history');
  }

  // Импорт CSV из файла

  Future<Map<String, int>> importUsersFromCsvFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (result == null || result.files.single.path == null) {
      return {'added': 0, 'updated': 0, 'errors': 1};
    }

    final file = File(result.files.single.path!);
    final content = await file.readAsString();
    return importUsersFromCsvString(content);
  }

  Future<Map<String, int>> importPenaltiesFromCsvFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (result == null || result.files.single.path == null) {
      return {'added': 0, 'updated': 0, 'errors': 1};
    }

    final file = File(result.files.single.path!);
    final content = await file.readAsString();
    return importPenaltiesFromCsvString(content);
  }

  Future<Map<String, int>> importUsersFromCsvString(String csvContent) async {
    final converter = const CsvToListConverter();
    final rows = converter.convert(csvContent, eol: '\n');
    int added = 0, errors = 0, updated = 0;

    if (rows.isEmpty) return {'added': 0, 'updated': 0, 'errors': 0};

    final header = rows[0].map((e) => e.toString().toLowerCase()).toList();
    int idxNick = header.indexOf('nickname');
    int idxGender = header.indexOf('gender');

    for (int i = 1; i < rows.length; i++) {
      try {
        final cols = rows[i];
        final nick = (idxNick != -1 && cols.length > idxNick)
            ? cols[idxNick].toString()
            : null;
        final gender = (idxGender != -1 && cols.length > idxGender)
            ? cols[idxGender].toString()
            : null;

        if (nick == null || nick.trim().isEmpty) {
          errors++;
          continue;
        }

        final existing = await getUserByNickname(nick.trim());
        final mappedGender = gender?.trim().toLowerCase();
        if (existing != null) {
          final user = User(
            id: existing.id,
            nickname: nick.trim(),
            gender: mappedGender,
          );
          await insertOrReplaceUser(user);
          updated++;
        } else {
          final user = User(
            id: _uuid.v4(),
            nickname: nick.trim(),
            gender: mappedGender,
          );
          await insertOrReplaceUser(user);
          added++;
        }
      } catch (_) {
        errors++;
      }
    }

    return {'added': added, 'updated': updated, 'errors': errors};
  }

  Future<Map<String, int>> importPenaltiesFromCsvString(
    String csvContent,
  ) async {
    final converter = const CsvToListConverter();
    final rows = converter.convert(csvContent, eol: '\n');
    int added = 0, errors = 0, updated = 0;

    if (rows.isEmpty) return {'added': 0, 'updated': 0, 'errors': 0};

    final header = rows[0].map((e) => e.toString().toLowerCase()).toList();
    int idxText = header.indexOf('text');
    int idxGender = header.indexOf('gender_restriction');

    for (int i = 1; i < rows.length; i++) {
      try {
        final cols = rows[i];
        final text = (idxText != -1 && cols.length > idxText)
            ? cols[idxText].toString()
            : null;
        final gender = (idxGender != -1 && cols.length > idxGender)
            ? cols[idxGender].toString()
            : null;

        if (text == null || text.trim().isEmpty) {
          errors++;
          continue;
        }

        final db = await database;
        final existing = await db.query(
          'penalties',
          where: 'LOWER(text) = ?',
          whereArgs: [text.trim().toLowerCase()],
          limit: 1,
        );
        if (existing.isNotEmpty) {
          final existingMap = existing.first;
          final p = Penalty(
            id: existingMap['id'].toString(),
            text: text.trim(),
            genderRestriction: gender?.trim().toLowerCase(),
          );
          await insertOrReplacePenalty(p);
          updated++;
        } else {
          final penalty = Penalty(
            id: _uuid.v4(),
            text: text.trim(),
            genderRestriction: gender?.trim().toLowerCase(),
          );
          await insertOrReplacePenalty(penalty);
          added++;
        }
      } catch (_) {
        errors++;
      }
    }

    return {'added': added, 'updated': updated, 'errors': errors};
  }
}
