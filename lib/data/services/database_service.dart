import 'package:sqflite/sqflite.dart';

class DatabaseService {
  Database? _database;

  bool get isInitialized => _database != null;

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
