import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Cópia local dos clientes (primeira entidade sincronizada).
/// Datas vêm do servidor: created_at/updated_at nunca são enviados pelo app.
@DataClassName('Cliente')
class Clientes extends Table {
  TextColumn get id => text()();
  TextColumn get oficinaId => text()();
  TextColumn get nome => text()();
  TextColumn get telefone => text().nullable()();
  TextColumn get whatsapp => text().nullable()();
  TextColumn get documento => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get endereco => text().nullable()();
  TextColumn get observacoes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Fila de saída (outbox): toda escrita local vira uma operação aqui e é
/// enviada ao servidor na ordem em que foi feita.
@DataClassName('ItemOutbox')
class SyncOutbox extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get tabela => text()();
  TextColumn get registroId => text()();

  /// 'insert' ou 'update'
  TextColumn get operacao => text()();

  /// JSON com os campos a enviar
  TextColumn get payload => text()();

  /// 'pendente' ou 'erro' (erro de regra de negócio/permissão: não trava a fila)
  TextColumn get status => text().withDefault(const Constant('pendente'))();
  TextColumn get erro => text().nullable()();
  DateTimeColumn get criadoEm => dateTime().withDefault(currentDateAndTime)();
}

/// Guarda o cursor de cada tabela (maior updated_at já recebido).
@DataClassName('EstadoSync')
class SyncEstado extends Table {
  TextColumn get chave => text()();
  TextColumn get valor => text()();

  @override
  Set<Column> get primaryKey => {chave};
}

@DriftDatabase(tables: [Clientes, SyncOutbox, SyncEstado])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'sysmec'));

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  /// Cache do perfil do usuário (função e oficina), para abrir o app sem internet.
  Future<void> salvarPerfilCache(String json) =>
      into(syncEstado).insertOnConflictUpdate(
          SyncEstadoCompanion.insert(chave: 'perfil', valor: json));

  Future<String?> lerPerfilCache() async {
    final linha = await (select(syncEstado)
          ..where((e) => e.chave.equals('perfil')))
        .getSingleOrNull();
    return linha?.valor;
  }

  Future<void> removerPerfilCache() =>
      (delete(syncEstado)..where((e) => e.chave.equals('perfil'))).go();

  /// Apaga tudo ao sair da conta: o aparelho não pode guardar dados de outra oficina.
  Future<void> limparTudo() async {
    await transaction(() async {
      for (final tabela in allTables) {
        await delete(tabela).go();
      }
    });
  }
}
