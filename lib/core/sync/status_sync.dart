import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sync_providers.dart';

/// Ícone de estado da sincronização para a barra do app. Toque = sincronizar agora.
class StatusSync extends ConsumerWidget {
  const StatusSync({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fila = ref.watch(outboxProvider).valueOrNull ?? const [];
    final pendentes = fila.where((i) => i.status == 'pendente').length;
    final erros = fila.where((i) => i.status == 'erro').length;

    final IconData icone;
    final String dica;
    if (erros > 0) {
      icone = Icons.cloud_off;
      dica = '$erros alteração(ões) rejeitada(s) pelo servidor';
    } else if (pendentes > 0) {
      icone = Icons.cloud_upload_outlined;
      dica = '$pendentes alteração(ões) aguardando envio';
    } else {
      icone = Icons.cloud_done_outlined;
      dica = 'Tudo sincronizado';
    }

    return IconButton(
      icon: Badge(
        isLabelVisible: pendentes + erros > 0,
        label: Text('${pendentes + erros}'),
        child: Icon(icone),
      ),
      tooltip: dica,
      onPressed: () => ref.read(syncEngineProvider).sincronizar(),
    );
  }
}
