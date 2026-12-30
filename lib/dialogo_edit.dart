import 'package:flutter/material.dart';
import 'itens.dart';

Future<String?> mostrarDialogoEditarCategoria(BuildContext context, String categoriaAtual) async {
  final controlador = TextEditingController(text: categoriaAtual);
  final novoNome = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Editar categoria'),
      content: TextField(controller: controlador, autofocus: true, textInputAction: TextInputAction.done, onSubmitted: (v) => Navigator.pop(ctx, v.trim()), decoration: const InputDecoration(labelText: 'Nome da categoria')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(ctx, controlador.text.trim()), child: const Text('Salvar')),
      ],
    ),
  );
  controlador.dispose();
  if (novoNome == null || novoNome.isEmpty || novoNome == categoriaAtual) return null;
  return novoNome;
}

Future<(String, String, double)?> mostrarDialogoEditarItem(BuildContext context, Itens item, List<String> tiposQuantidade) async {
  final nomeCtrl = TextEditingController(text: item.nome);
  final qtdTexto = item.quantidade % 1 == 0 ? item.quantidade.toInt().toString() : item.quantidade.toString().replaceAll('.', ',');
  final qtdCtrl = TextEditingController(text: qtdTexto);
  final opcoesTipo = tiposQuantidade.contains(item.tipoQuantidade) ? tiposQuantidade : [item.tipoQuantidade, ...tiposQuantidade];
  var tipoEscolhido = item.tipoQuantidade;

  final resultado = await showDialog<(String, String, double)>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: const Text('Editar item'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nomeCtrl, autofocus: true, textInputAction: TextInputAction.next, decoration: const InputDecoration(labelText: 'Nome do item')),
          const SizedBox(height: 12),
          TextField(controller: qtdCtrl, textInputAction: TextInputAction.done, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Editar quantidade')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: tipoEscolhido,
            decoration: const InputDecoration(labelText: 'Tipo de quantidade'),
            items: [for (final tipo in opcoesTipo) DropdownMenuItem(value: tipo, child: Text(tipo))],
            onChanged: (valor) {
              if (valor != null) setDialogState(() => tipoEscolhido = valor);
            },
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final nomeLimpo = nomeCtrl.text.trim();
              if (nomeLimpo.isEmpty) return;
              final qtdParse = double.tryParse(qtdCtrl.text.replaceAll(',', '.').trim());
              final qtdFinal = (qtdParse ?? item.quantidade).clamp(0, double.infinity).toDouble();
              Navigator.pop(ctx, (nomeLimpo, tipoEscolhido, qtdFinal));
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    ),
  );
  nomeCtrl.dispose();
  qtdCtrl.dispose();
  return resultado;
}
