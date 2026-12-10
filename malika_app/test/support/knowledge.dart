import 'package:malika_app/knowledge/knowledge_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<KnowledgeStore> openTestStore({int maxBytes = 200 * 1024 * 1024}) {
  sqfliteFfiInit();
  return KnowledgeStore.open(
    inMemoryDatabasePath,
    maxBytes: maxBytes,
    factory: databaseFactoryFfiNoIsolate,
    singleInstance: false,
  );
}
