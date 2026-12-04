import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import 'itens.dart';

class ResultadoImportacaoJson {
  final String nomeLista;
  final List<Itens> itens;
  final List<String> novosTipos;

  const ResultadoImportacaoJson({
    required this.nomeLista,
    required this.itens,
    required this.novosTipos,
  });
}

class ListasConfig {
  static const _chaveToken = 'github_token_lista_compras';

  static String obterTokenGitHub() {
    return web.window.localStorage.getItem(_chaveToken) ?? '';
  }

  static void salvarTokenGitHub(String token) {
    final limpo = token.trim();
    if (limpo.isEmpty) {
      web.window.localStorage.removeItem(_chaveToken);
    } else {
      web.window.localStorage.setItem(_chaveToken, limpo);
    }
  }

  static Map<String, dynamic> exportarParaJson({
    required String nomeLista,
    required List<Itens> itens,
  }) {
    final Map<String, List<dynamic>> categorias = {};

    for (final item in itens) {
      final catLimpa = item.categoria.trim();
      final cat = catLimpa.isEmpty ? 'GERAL' : catLimpa;
      final qtd = item.quantidade == item.quantidade.roundToDouble()
          ? item.quantidade.toInt()
          : item.quantidade;

      categorias.putIfAbsent(cat, () => []).add({
        'nome': item.nome,
        'quantidade': qtd,
        'tipo': item.tipoQuantidade,
      });
    }

    return {
      'nomeLista': nomeLista,
      'categorias': categorias,
    };
  }

  static Future<(int status, String body)> _requisicaoHttp({
    required String metodo,
    required String url,
    required Map<String, String> headers,
    String? corpo,
  }) {
    final completer = Completer<(int, String)>();
    final req = web.XMLHttpRequest();
    req.open(metodo, url);
    headers.forEach((chave, valor) {
      req.setRequestHeader(chave, valor);
    });

    req.addEventListener(
      'loadend',
      ((web.Event _) {
        if (!completer.isCompleted) {
          completer.complete((req.status, req.responseText));
        }
      }).toJS,
    );

    req.addEventListener(
      'error',
      ((web.Event _) {
        if (!completer.isCompleted) {
          completer.completeError(
            Exception('Falha de rede ao conectar ao GitHub.'),
          );
        }
      }).toJS,
    );

    if (corpo != null) {
      req.send(corpo.toJS);
    } else {
      req.send();
    }

    return completer.future;
  }

  static Future<void> salvarNoGitHub({
    required String dono,
    required String repositorio,
    required String caminhoArquivo,
    required String nomeLista,
    required List<Itens> itens,
    String branch = 'main',
    String mensagemCommit = 'Atualiza lista via app',
  }) async {
    final token = obterTokenGitHub();
    if (token.isEmpty) {
      throw Exception('Configure o token do GitHub antes de salvar.');
    }

    final url =
        'https://api.github.com/repos/$dono/$repositorio/contents/$caminhoArquivo';
    final headers = {
      'Authorization': 'Bearer $token',
      'Accept': 'application/vnd.github+json',
      'X-GitHub-Api-Version': '2022-11-28',
      'Content-Type': 'application/json',
    };

    String? shaAtual;
    final (statusGet, bodyGet) = await _requisicaoHttp(
      metodo: 'GET',
      url: '$url?ref=$branch',
      headers: headers,
    );

    if (statusGet == 200) {
      final dados = jsonDecode(bodyGet) as Map<String, dynamic>;
      shaAtual = dados['sha'] as String?;
    } else if (statusGet != 404) {
      throw Exception('Erro ao consultar arquivo ($statusGet).');
    }

    final payload = exportarParaJson(nomeLista: nomeLista, itens: itens);
    final jsonFormatado = const JsonEncoder.withIndent('  ').convert(payload);
    final base64Conteudo = base64Encode(utf8.encode(jsonFormatado));

    final (statusPut, bodyPut) = await _requisicaoHttp(
      metodo: 'PUT',
      url: url,
      headers: headers,
      corpo: jsonEncode({
        'message': mensagemCommit,
        'content': base64Conteudo,
        'branch': branch,
        if (shaAtual != null) 'sha': shaAtual,
      }),
    );

    if (statusPut != 200 && statusPut != 201) {
      throw Exception('Erro ao salvar no GitHub ($statusPut): $bodyPut');
    }
  }

  static ResultadoImportacaoJson? montarListaDeJson(
    Map<String, dynamic> dados,
    List<String> tiposAtuais,
  ) {
    final nomeBruto = (dados['nomeLista'] ?? dados['nome'] ?? 'Nova Lista')
        .toString()
        .trim();
    final nomeLista = nomeBruto.isEmpty ? 'Nova Lista' : nomeBruto;
    final categoriasMap = dados['categorias'];

    if (categoriasMap is! Map) return null;

    final novosItens = <Itens>[];
    final novosTipos = List<String>.from(tiposAtuais);

    categoriasMap.forEach((catChave, itensVal) {
      final catUpper = catChave.toString().trim().toUpperCase();
      if (catUpper.isEmpty || itensVal is! List) return;

      for (var i = 0; i < itensVal.length; i++) {
        final raw = itensVal[i];
        if (raw is! Map) continue;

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
    });

    return ResultadoImportacaoJson(
      nomeLista: nomeLista,
      itens: novosItens,
      novosTipos: novosTipos,
    );
  }

  static Future<void> abrirDialogoGerenciarListas({
    required BuildContext context,
    required Map<String, List<Itens>> listas,
    required String listaAtiva,
    required ValueChanged<String> aoSelecionarLista,
    required ValueChanged<String> aoCriarLista,
    required void Function(String antigo, String novo) aoRenomearLista,
    required ValueChanged<String> aoExcluirLista,
  }) async {
    final controladorNome = TextEditingController();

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
                    selected: nome == listaAtiva,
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
                              setDialogState(() {});
                            }
                          },
                        ),
                        if (listas.length > 1)
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: () {
                              aoExcluirLista(nome);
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
