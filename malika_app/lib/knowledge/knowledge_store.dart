import 'dart:convert';

import 'package:sqflite/sqflite.dart';

class KnowledgeHit {
  const KnowledgeHit({required this.title, required this.snippet, required this.source});
  final String title;
  final String snippet;

  /// `online`, `saved` yoki `topic`.
  final String source;
}

/// Internetsiz qidiriladigan ma'lumot zaxirasi (SQLite FTS5).
class KnowledgeStore {
  KnowledgeStore._(this.database, this.maxBytes);

  final Database database;
  final int maxBytes;

  static Future<KnowledgeStore> open(
    String path, {
    int maxBytes = 200 * 1024 * 1024,
    DatabaseFactory? factory,
    bool singleInstance = true,
  }) async {
    final db = await (factory ?? databaseFactory).openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: singleInstance,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE entries(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              source TEXT NOT NULL,
              title TEXT NOT NULL,
              body TEXT NOT NULL,
              bytes INTEGER NOT NULL,
              created_at INTEGER NOT NULL
            )''');
          await db.execute(
            'CREATE VIRTUAL TABLE entries_fts USING fts5(text, tokenize="unicode61")',
          );
        },
      ),
    );
    return KnowledgeStore._(db, maxBytes);
  }

  Future<void> add({required String source, required String title, required String body}) async {
    final bytes = utf8.encode(title).length + utf8.encode(body).length;
    await database.transaction((tx) async {
      final id = await tx.insert('entries', {
        'source': source,
        'title': title,
        'body': body,
        'bytes': bytes,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      await tx.insert('entries_fts', {'rowid': id, 'text': searchText('$title $body')});
    });
    await prune();
  }

  Future<List<KnowledgeHit>> search(String q, {int limit = 5}) async {
    final tokens = searchTokens(q);
    if (tokens.isEmpty) return const [];
    final match = tokens.map((t) => '"$t"*').join(' OR ');
    final rows = await database.rawQuery('''
      SELECT e.title, e.body, e.source FROM entries_fts f
      JOIN entries e ON e.id = f.rowid
      WHERE entries_fts MATCH ?
      ORDER BY bm25(entries_fts)
      LIMIT ?''', [match, limit]);
    return [
      for (final r in rows)
        KnowledgeHit(
          title: r['title'] as String,
          snippet: _snippet(r['body'] as String),
          source: r['source'] as String,
        ),
    ];
  }

  /// Umumiy hajm [maxBytes] dan oshsa, eng eski yozuvlarni o'chiradi.
  Future<void> prune() async {
    var total = Sqflite.firstIntValue(
          await database.rawQuery('SELECT COALESCE(SUM(bytes), 0) FROM entries'),
        ) ??
        0;
    while (total > maxBytes) {
      final oldest = await database.query('entries', columns: ['id', 'bytes'], orderBy: 'id', limit: 1);
      if (oldest.isEmpty) break;
      final id = oldest.first['id'] as int;
      await database.delete('entries', where: 'id = ?', whereArgs: [id]);
      await database.delete('entries_fts', where: 'rowid = ?', whereArgs: [id]);
      total -= oldest.first['bytes'] as int;
    }
  }

  static String _snippet(String body) => body.length <= 300 ? body : '${body.substring(0, 300)}…';
}

final _apostrophes = RegExp("['\u2018\u2019\u02BB\u02BC`]");
final _word = RegExp(r'[\p{L}\p{N}]+', unicode: true);

/// Apostroflarni olib tashlab, kichik harfga o'tkazadi: `O‘zbek` → `ozbek`.
String searchText(String s) => s.replaceAll(_apostrophes, '').toLowerCase();

List<String> searchTokens(String q) =>
    _word.allMatches(searchText(q)).map((m) => m.group(0)!).toList();
