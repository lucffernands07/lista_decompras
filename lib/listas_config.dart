import 'package:flutter/material.dart';
import 'itens.dart';

class ListasConfig {
  static Map<String, List<Itens>> decodificarListasSalvas(
    Map<String, dynamic> decoded,
  ) {
    final carregadas = <String, List<Itens>>{};
    decoded.forEach((nomeLista, itensRaw) {
      if (itensRaw is List) {
        carregadas[nomeLista] = itensRaw
            .map((e) => Itens.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
    });
    return carregadas;
  }

  static Map<String, dynamic> serializarListas(
    Map<String, List<Itens>> listas,
  ) {
    final serializavel = <String, dynamic>{};
    listas.forEach((nome, lista) {
      serializavel[nome] = lista.map((e) => e.toMap()).toList();
    });
    return serializavel;
  }

  static ({
    String nomeLista,
    List<Itens> itens,
    List<String> tiposAtualizados,
  })? montarListaDeJson(
    Map<String, dynamic> dados,
    List<String> tiposAtuais,
  ) {
    final nomeBruto = (dados['nomeLista'] ?? dados['nome'] ?? '').toString().trim();
    final categoriasMap = dados['categorias'];

    if (nomeBruto.isEmpty || categoriasMap is! Map) {
      return null;
    }

    final novosItens = <Itens>[];
    final novosTipos = List<String>.from(tiposAtuais);

    categoriasMap.forEach((catChave, itensVal) {
      final catUpper = catChave.toString().trim().toUpperCase();
      if (catUpper.isEmpty || itensVal is! List) return;

      for (var i = 0; i < itensVal.length; i++) {
        final raw = itensVal[i];
        if (raw is Map) {
          final nome = (raw['nome'] ?? '').toString().trim();
          if (nome.isEmpty) continue;

          final qtdRaw = raw['quantidade'] ?? 1;
          final quantidade = qtdRaw is num
              ? qtdRaw.toDouble()
              : double.tryParse(qtdRaw.toString().replaceAll(',', '.')) ?? 1.0;

          final tipo = (raw['tipo'] ?? raw['tipoQuantidade'] ?? 'UN')
              .toString()
              .trim()
              .toUpperCase();
          if (tipo.isNotEmpty && !novosTipos.contains(tipo)) {
            novosTipos.add(tipo);
          }

          novosItens.add(
            Itens(
              id: '${DateTime.now().microsecondsSinceEpoch}_$i',
              nome: nome,
              categoria: catUpper,
              tipoQuantidade: tipo.isEmpty ? 'UN' : tipo,
              quantidade: quantidade,
            ),
          );
        }
      }
    });

    return (
      nomeLista: nomeBruto,
      itens: novosItens,
      tiposAtualizados: novosTipos,
    );
  }

  static Future<void> mostrarModalGerenciador({
    required BuildContext context,
    required Map<String, List<Itens>> listas,
    required String listaAtiva,
    required ValueChanged<String> aoSelecionarLista,
    required ValueChanged<String> aoCriarLista,
    required void Function(String nomeAntigo, String nomeNovo) aoRenomearLista,
    required ValueChanged<String> aoExcluirLista,
  }) async {
    final controladorNome = TextEditingController();
    var ativaLocal = listaAtiva;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Listas'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controladorNome,
                        decoration: const InputDecoration(
                          labelText: 'Nome da nova lista',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        final nome = controladorNome.text.trim();
                        if (nome.isEmpty) return;
                        aoCriarLista(nome);
                        ativaLocal = nome;
                        setDialogState(() {});
                        controladorNome.clear();
                      },
                      child: const Text('Criar'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...listas.keys.map(
                  (nome) => ListTile(
                    dense: true,
                    selected: nome == ativaLocal,
                    title: Text(nome),
                    subtitle: Text('${(listas[nome] ?? []).length} item(ns)'),
                    onTap: () {
                      aoSelecionarLista(nome);
                      Navigator.of(context).pop();
                    },
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, size: 18),
                          onPressed: () async {
                            final ctrl = TextEditingController(text: nome);
                            final renomeado = await showDialog<String>(
                              context: context,
                              builder: (c) => AlertDialog(
                                title: const Text('Editar lista'),
                                content: TextField(
                                  controller: ctrl,
                                  autofocus: true,
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(c).pop(),
                                    child: const Text('Cancelar'),
                                  ),
                                  FilledButton(
                                    onPressed: () =>
                                        Navigator.of(c).pop(ctrl.text.trim()),
                                    child: const Text('Salvar'),
                                  ),
                                ],
                              ),
                            );
                            ctrl.dispose();
                            if (renomeado != null &&
                                renomeado.isNotEmpty &&
                                renomeado != nome) {
                              aoRenomearLista(nome, renomeado);
                              if (ativaLocal == nome) {
                                ativaLocal = renomeado;
                              }
                              setDialogState(() {});
                            }
                          },
                        ),
                        if (listas.length > 1)
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: () {
                              aoExcluirLista(nome);
                              if (ativaLocal == nome) {
                                ativaLocal = listas.keys.first;
                              }
                              setDialogState(() {});
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Fechar'),
            ),
          ],
        ),
      ),
    );
    controladorNome.dispose();
  }
}
