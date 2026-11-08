import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../api.dart';

class Store {
  static Database? _db;

  static Future<Database> get db async => _db ??= await openDatabase(
        join(await getDatabasesPath(), 'listenai_local.db'),
        version: 1,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE sessions (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, created_at TEXT, '
            'audio_path TEXT, status TEXT, error TEXT, progress TEXT, transcript TEXT, report TEXT, '
            'mode TEXT, level TEXT)',
          );
          await db.execute(
            'CREATE TABLE questions (id INTEGER PRIMARY KEY AUTOINCREMENT, session_id INTEGER, '
            'question TEXT, answer TEXT, created_at TEXT)',
          );
        },
        onOpen: (db) => db.rawUpdate(
          "UPDATE sessions SET progress = NULL, error = 'Stopped because the app was closed. Try again.', "
          "status = CASE WHEN status = 'transcribing' THEN 'uploaded' "
          "WHEN report IS NOT NULL THEN 'ready' ELSE 'transcribed' END "
          "WHERE status IN ('transcribing', 'generating')",
        ),
      );

  static String get now => DateTime.now().toIso8601String().split('.').first;

  static Future<List<Map<String, dynamic>>> sessions() async {
    final rows = await (await db).query(
      'sessions',
      columns: ['id', 'title', 'created_at', 'status', 'mode'],
      orderBy: 'id DESC',
    );
    return rows.map(Map<String, dynamic>.of).toList();
  }

  static Future<Map<String, dynamic>> find(int id) async {
    final rows = await (await db).query('sessions', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) throw const ApiException('Session not found.');
    final session = Map<String, dynamic>.of(rows.first);
    final report = session['report'] as String?;
    session['report'] = report == null ? null : jsonDecode(report);
    return session;
  }

  static Future<int> addSession(String title, String audioPath) async => (await db).insert('sessions', {
        'title': title,
        'created_at': now,
        'audio_path': audioPath,
        'status': 'uploaded',
      });

  static Future<void> update(int id, Map<String, Object?> values) async =>
      (await db).update('sessions', values, where: 'id = ?', whereArgs: [id]);

  static Future<List<Map<String, Object?>>> questions(int id) async => (await db).query(
        'questions',
        columns: ['question', 'answer'],
        where: 'session_id = ?',
        whereArgs: [id],
        orderBy: 'id',
      );

  static Future<void> addQuestion(int id, String question, String answer) async =>
      (await db).insert('questions', {
        'session_id': id,
        'question': question,
        'answer': answer,
        'created_at': now,
      });

  static Future<void> delete(int id) async {
    final database = await db;
    await database.delete('questions', where: 'session_id = ?', whereArgs: [id]);
    await database.delete('sessions', where: 'id = ?', whereArgs: [id]);
  }
}
