import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../database/app_database.dart';

/// Motor de sincronização offline-first.
///
/// Contrato com o servidor (veja supabase/README.md):
///  * ENVIO: INSERT com "ignorar duplicados" e UPDATE só com os campos alterados.
///    Nunca enviar created_at, updated_at, numero, saldos de estoque ou totais.
///  * RECEBIMENTO: incremental por updated_at, com margem de segurança no
///    início de cada rodada. Registros apagados chegam com deleted_at.
///  * Registros com alteração local pendente não são sobrescritos pelo servidor.
class SyncEngine {
  SyncEngine(this._db, this._client);

  final AppDatabase _db;
  final SupabaseClient _client;

  bool _rodando = false;
  Timer? _timer;
  StreamSubscription<List<ConnectivityResult>>? _conexao;

  static const _margem = Duration(minutes: 2);
  static const _pagina = 500;

  void iniciar() {
    sincronizar();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => sincronizar());
    _conexao = Connectivity().onConnectivityChanged.listen((resultados) {
      if (!resultados.contains(ConnectivityResult.none)) sincronizar();
    });
  }

  void parar() {
    _timer?.cancel();
    _conexao?.cancel();
  }

  /// Uma rodada completa: envia a fila e depois busca as mudanças do servidor.
  Future<void> sincronizar() async {
    if (_rodando || _client.auth.currentSession == null) return;
    _rodando = true;
    try {
      await _enviar();
      await _receberClientes();
    } catch (e) {
      // Sem rede ou sessão expirada: tenta de novo na próxima rodada.
      debugPrint('Sincronização interrompida: $e');
    } finally {
      _rodando = false;
    }
  }

  Future<void> _enviar() async {
    final itens = await (_db.select(_db.syncOutbox)
          ..where((o) => o.status.equals('pendente'))
          ..orderBy([(o) => OrderingTerm.asc(o.id)]))
        .get();

    for (final item in itens) {
      final dados = jsonDecode(item.payload) as Map<String, dynamic>;
      try {
        if (item.operacao == 'insert') {
          await _client
              .from(item.tabela)
              .upsert(dados, onConflict: 'id', ignoreDuplicates: true);
        } else {
          final alteracoes = Map<String, dynamic>.of(dados)
            ..remove('id')
            ..remove('oficina_id');
          await _client
              .from(item.tabela)
              .update(alteracoes)
              .eq('id', item.registroId);
        }
        await (_db.delete(_db.syncOutbox)..where((o) => o.id.equals(item.id)))
            .go();
      } on PostgrestException catch (e) {
        // Sessão expirada: interrompe sem marcar erro.
        if (e.code == 'PGRST301' || e.code == 'PGRST303') rethrow;
        // Regra de negócio ou permissão: marca a operação e segue com a fila.
        await (_db.update(_db.syncOutbox)..where((o) => o.id.equals(item.id)))
            .write(
          SyncOutboxCompanion(
            status: const Value('erro'),
            erro: Value('${e.code ?? ''} ${e.message}'.trim()),
          ),
        );
      }
      // Qualquer outro erro (rede) sobe e interrompe a rodada, preservando a ordem.
    }
  }

  Future<DateTime?> _lerCursor(String chave) async {
    final linha = await (_db.select(_db.syncEstado)
          ..where((e) => e.chave.equals(chave)))
        .getSingleOrNull();
    return linha == null ? null : DateTime.tryParse(linha.valor);
  }

  Future<void> _gravarCursor(String chave, DateTime valor) {
    return _db.into(_db.syncEstado).insertOnConflictUpdate(
          SyncEstadoCompanion.insert(
              chave: chave, valor: valor.toUtc().toIso8601String()),
        );
  }

  Future<void> _receberClientes() async {
    const chave = 'cursor:clientes';
    final salvo = await _lerCursor(chave);
    // A margem vale só no início da rodada; dentro dela o cursor avança estritamente.
    var consulta = salvo?.subtract(_margem);
    var maior = salvo;

    while (true) {
      var q = _client.from('clientes').select();
      if (consulta != null) {
        q = q.gt('updated_at', consulta.toUtc().toIso8601String());
      }
      final linhas =
          await q.order('updated_at', ascending: true).limit(_pagina);
      if (linhas.isEmpty) break;

      final comPendencia = await _idsComPendencia('clientes');
      await _db.batch((b) {
        for (final j in linhas) {
          if (comPendencia.contains(j['id'])) continue;
          b.insert(
            _db.clientes,
            ClientesCompanion(
              id: Value(j['id'] as String),
              oficinaId: Value(j['oficina_id'] as String),
              nome: Value(j['nome'] as String),
              telefone: Value(j['telefone'] as String?),
              whatsapp: Value(j['whatsapp'] as String?),
              documento: Value(j['documento'] as String?),
              email: Value(j['email'] as String?),
              endereco: Value(j['endereco'] as String?),
              observacoes: Value(j['observacoes'] as String?),
              createdAt: Value(_data(j['created_at'])),
              updatedAt: Value(_data(j['updated_at'])),
              deletedAt: Value(_data(j['deleted_at'])),
            ),
            mode: InsertMode.insertOrReplace,
          );
        }
      });

      final ultimo = _data(linhas.last['updated_at'])!;
      consulta = ultimo;
      if (maior == null || ultimo.isAfter(maior)) maior = ultimo;
      if (linhas.length < _pagina) break;
    }

    if (maior != null) await _gravarCursor(chave, maior);
  }

  Future<Set<String>> _idsComPendencia(String tabela) async {
    final itens = await (_db.select(_db.syncOutbox)
          ..where((o) => o.tabela.equals(tabela) & o.status.equals('pendente')))
        .get();
    return itens.map((i) => i.registroId).toSet();
  }

  DateTime? _data(Object? valor) =>
      valor == null ? null : DateTime.parse(valor as String);
}
