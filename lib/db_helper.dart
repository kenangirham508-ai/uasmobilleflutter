
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static Database? _db;

  Future<Database> get db async {
    _db ??= await initDb();
    return _db!;
  }

  initDb() async {
    final path = join(await getDatabasesPath(), 'app.db');
    return openDatabase(path, version: 1, onCreate: (db, v) async {
      await db.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT,
        password TEXT
      )''');
      await db.execute('''
      CREATE TABLE tasks(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        description TEXT
      )''');
      await db.insert('users', {'username':'admin','password':'1234'});
    });
  }

  login(String u, String p) async {
    final database = await db;
    return database.query('users',
        where: 'username=? AND password=?', whereArgs: [u, p]);
  }

  getTasks() async {
    final database = await db;
    return database.query('tasks');
  }

  insertTask(Map<String,dynamic> data) async {
    final database = await db;
    return database.insert('tasks', data);
  }

  updateTask(int id, Map<String,dynamic> data) async {
    final database = await db;
    return database.update('tasks', data, where: 'id=?', whereArgs: [id]);
  }

  deleteTask(int id) async {
    final database = await db;
    return database.delete('tasks', where: 'id=?', whereArgs: [id]);
  }
}
