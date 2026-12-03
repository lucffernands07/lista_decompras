import 'package:flutter/material.dart';
import 'itens.dart';

Future<String?> mostrarDialogoEditarCategoria(
  BuildContext context,
  String categoriaAtual,
) async {
  final controlador = TextEditingController(text: categoriaAtual);
  final novoNome = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Editar categoria'),
      content: TextField(
        controller: controlador,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (val) => Navigator.of(context).pop(val.trim()),
        decoration: const InputDecoration(
          labelText: 'Nome da categoria',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(controlador.text.trim()),
          child: const Text('Salvar'),
        ),
      ],
    ),
  );
  controlador.dispose();

  if (novoNome == null || novoNome.isEmpty || novoNome == categoriaAtual) {
    return null;
  }
  return novoNome;
}

Future<(String, String)?> mostrarDialogoEditarItem(
  BuildContext context,
  Itens item,
  List<String> tiposQuantidade,
) async {
  final controladorNome = TextEditingController(text: item.nome);
  final opcoesTipo = tiposQuantidade.contains(item.tipoQuantidade)
      ? tiposQuantidade
      : [item.tipoQuantidade, ...tiposQuantidade];
  String tipoEscolhido = item.tipoQuantidade;

  final resultado = await showDialog<(String, String)>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text('Editar item'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controladorNome,
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Nome do item',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: tipoEscolhido,
              decoration: const InputDecoration(
                labelText: 'Tipo de quantidade',
              ),
              items: opcoesTipo
                  .map(
                    (tipo) => DropdownMenuItem(
                      value: tipo,
                      child: Text(tipo),
                    ),
                  )
                  .toList(),
              onChanged: (valor) {
                if (valor != null) {
                  setDialogState(() => tipoEscolhido = valor);
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final nomeLimpo = controladorNome.text.trim();
              if (nomeLimpo.isEmpty) return;
              Navigator.of(context).pop((nomeLimpo, tipoEscolhido));
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    ),
  );
  controladorNome.dispose();
  return resultado;
}
