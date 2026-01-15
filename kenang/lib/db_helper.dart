import 'dart:async';
import 'dart:io';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class DBHelper {
  static final DBHelper _instance = DBHelper._internal();
  factory DBHelper() => _instance;
  DBHelper._internal();

  static Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, 'taskup.db');
    return await openDatabase(path, version: 1, onCreate: _onCreate);
  }

  FutureOr<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        email TEXT,
        password TEXT
      )
    ''');
  }

  Future<int> insertOrUpdateUser(Map<String, dynamic> user) async {
    final database = await db;
    // try update first by username
    final existing = await database.query('users', where: 'username = ?', whereArgs: [user['username']]);
    if (existing.isNotEmpty) {
      final id = existing.first['id'] as int;
      await database.update('users', user, where: 'id = ?', whereArgs: [id]);
      return id;
    } else {
      return await database.insert('users', user);
    }
  }

  Future<Map<String, dynamic>?> getUserById(int id) async {
    final database = await db;
    final res = await database.query('users', where: 'id = ?', whereArgs: [id]);
    if (res.isEmpty) return null;
    return res.first;
  }

  Future<Map<String, dynamic>?> getUserByUsername(String username) async {
    final database = await db;
    final res = await database.query('users', where: 'username = ?', whereArgs: [username]);
    if (res.isEmpty) return null;
    return res.first;
  }

  Future<int> updateUserById(int id, Map<String, dynamic> user) async {
    final database = await db;
    return await database.update('users', user, where: 'id = ?', whereArgs: [id]);
  }
}
