import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/sync/status_sync.dart';
import '../auth/perfil.dart';
import 'cliente_form_page.dart';
import 'clientes_repository.dart';

class ClientesPage extends ConsumerStatefulWidget {
  const ClientesPage({super.key, required this.perfil});

  final Perfil perfil;

  @override
  ConsumerState<ClientesPage> createState() => _ClientesPageState();
}

class _ClientesPageState extends ConsumerState<ClientesPage> {
  String _busca = '';

  void _abrirForm([String? clienteId]) {
    Navigator.of(context).push(
      MaterialPageRoute(
          builder: (_) =>
              ClienteFormPage(perfil: widget.perfil, clienteId: clienteId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clientes = ref.watch(clientesProvider(_busca));

    return Scaffold(
      appBar:
          AppBar(title: const Text('Clientes'), actions: const [StatusSync()]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirForm(),
        icon: const Icon(Icons.add),
        label: const Text('Novo cliente'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Buscar por nome ou telefone',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _busca = v),
            ),
          ),
          Expanded(
            child: clientes.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Erro ao ler clientes: $e')),
              data: (lista) => lista.isEmpty
                  ? const Center(child: Text('Nenhum cliente encontrado'))
                  : ListView.separated(
                      itemCount: lista.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final c = lista[i];
                        final contato = c.whatsapp ?? c.telefone;
                        return ListTile(
                          title: Text(c.nome),
                          subtitle: contato == null ? null : Text(contato),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _abrirForm(c.id),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
