import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'phone_action.dart';

class ActionLogEntry {
  const ActionLogEntry(this.at, this.action, this.allowed, this.error);
  final DateTime at;
  final Map<String, Object?> action;
  final bool allowed;
  final String? error;
}

/// Har bir so'ralgan amal va Ustozning javobi yoziladigan jurnal.
class ActionLog {
  ActionLog._(this._db);

  final Database _db;

  static Future<ActionLog> open(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS action_log(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        at INTEGER NOT NULL,
        action TEXT NOT NULL,
        allowed INTEGER NOT NULL,
        error TEXT
      )''');
    return ActionLog._(db);
  }

  Future<void> record(PhoneAction a, bool allowed, {String? error}) => _db.insert('action_log', {
        'at': DateTime.now().millisecondsSinceEpoch,
        'action': jsonEncode(a.toJson()),
        'allowed': allowed ? 1 : 0,
        'error': error,
      });

  Future<List<ActionLogEntry>> recent(int n) async {
    final rows = await _db.query('action_log', orderBy: 'id DESC', limit: n);
    return [
      for (final r in rows)
        ActionLogEntry(
          DateTime.fromMillisecondsSinceEpoch(r['at'] as int),
          jsonDecode(r['action'] as String) as Map<String, Object?>,
          r['allowed'] == 1,
          r['error'] as String?,
        ),
    ];
  }
}
