import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../providers.dart';
import 'sync_engine.dart';

/// Vive enquanto a tela inicial estiver aberta (usuário logado).
final syncEngineProvider = Provider.autoDispose<SyncEngine>((ref) {
  final engine =
      SyncEngine(ref.watch(databaseProvider), ref.watch(supabaseProvider));
  engine.iniciar();
  ref.onDispose(engine.parar);
  return engine;
});

/// Operações ainda não enviadas (status 'pendente') ou rejeitadas pelo servidor ('erro').
final outboxProvider = StreamProvider.autoDispose<List<ItemOutbox>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.syncOutbox)..orderBy([(o) => OrderingTerm.asc(o.id)]))
      .watch();
});
