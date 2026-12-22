import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/sync/status_sync.dart';
import '../../core/sync/sync_providers.dart';
import '../auth/perfil.dart';
import '../auth/sair.dart';
import 'modulos.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key, required this.perfil});

  final Perfil perfil;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Mantém o motor de sincronização ativo enquanto o usuário está logado.
    ref.watch(syncEngineProvider);
    final modulos = modulosPara(perfil.funcao);

    return Scaffold(
      appBar: AppBar(
        title: const Text('SysMec'),
        actions: [
          const StatusSync(),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sair',
            onPressed: () => sair(context, ref),
          ),
        ],
      ),
      body: ListView(
        children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(perfil.nome),
            subtitle: Text(perfil.funcao.rotulo),
          ),
          const Divider(),
          for (final m in modulos)
            ListTile(
              leading: Icon(m.icone),
              title: Text(m.titulo),
              subtitle: m.pronto ? null : const Text('Em breve'),
              enabled: m.pronto,
              trailing: m.pronto ? const Icon(Icons.chevron_right) : null,
              onTap: m.pronto
                  ? () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => m.abrir!(perfil)))
                  : null,
            ),
        ],
      ),
    );
  }
}
