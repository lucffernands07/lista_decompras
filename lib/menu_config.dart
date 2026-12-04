import 'dart:convert';
import 'package:flutter/material.dart';
import 'dialogo_edit.dart';
import 'itens.dart';
import 'listas_config.dart';

typedef ImportarJsonCallback = void Function(Map<String, dynamic> dados);

class MenuConfig extends StatefulWidget {
  final List<String> tiposQuantidade;
  final TextEditingController controladorNovoTipo;
  final VoidCallback aoAdicionarTipo;
  final List<Itens> itens;
  final bool temaEscuro;
  final ValueChanged<bool> aoMudarTema;
  final VoidCallback aoForcarSincronizacao;
  final ImportarJsonCallback aoImportarJson;
  final void Function(String categoriaAntiga, String categoriaNova)
      aoRenomearCategoria;
  final void Function(
    Itens item,
    String novoNome,
    String novoTipoQuantidade,
  ) aoEditarItem;
  final ValueChanged<Itens> aoRemoverItem;
  final VoidCallback aoLogoff;

  const MenuConfig({
    super.key,
    required this.tiposQuantidade,
    required this.controladorNovoTipo,
    required this.aoAdicionarTipo,
    required this.itens,
    required this.temaEscuro,
    required this.aoMudarTema,
    required this.aoForcarSincronizacao,
    required this.aoImportarJson,
    required this.aoRenomearCategoria,
    required this.aoEditarItem,
    required this.aoRemoverItem,
    required this.aoLogoff,
  });

  @override
  State<MenuConfig> createState() => _MenuConfigState();
}

class _MenuConfigState extends State<MenuConfig> {
  final _ctrlCat = TextEditingController();
  final _ctrlItem = TextEditingController();
  final _ctrlCatItem = TextEditingController();
  final Map<String, bool> _abertos = {
    'aparencia': false,
    'tipos': false,
    'categorias': false,
    'itens': false,
  };
  String _tipoNovoItem = 'UN';
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    if (widget.tiposQuantidade.isNotEmpty) {
      _tipoNovoItem = widget.tiposQuantidade.first;
    }
  }

  @override
  void dispose() {
    _ctrlCat.dispose();
    _ctrlItem.dispose();
    _ctrlCatItem.dispose();
    super.dispose();
  }

  Future<void> _abrirDialogoJson() async {
    const tokenBuild = String.fromEnvironment('TOKEN_LISTA_DECOMPRAS');
    final tokenSalvo = ListasConfig.obterTokenGitHub().trim();
    final ctrlJson = TextEditingController();
    final ctrlToken = TextEditingController(
      text: tokenSalvo.isNotEmpty ? tokenSalvo : tokenBuild,
    );
    String? erro;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('ENVIAR JSON'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: ctrlJson,
                  maxLines: 7,
                  decoration: InputDecoration(
                    labelText: 'JSON DA LISTA',
                    errorText: erro,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: ctrlToken,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'TOKEN GITHUB (github_pat_...)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('CANCELAR'),
            ),
            FilledButton(
              onPressed: () async {
                Map<String, dynamic> dados;
                try {
                  final raw = jsonDecode(ctrlJson.text.trim());
                  if (raw is! Map<String, dynamic>) {
                    setDialog(() => erro = 'Use um objeto JSON válido.');
                    return;
                  }
                  dados = raw;
                } catch (_) {
                  setDialog(() => erro = 'JSON inválido.');
                  return;
                }

                final token = ctrlToken.text.trim().isNotEmpty
                    ? ctrlToken.text.trim()
                    : tokenBuild.trim();
                if (token.isNotEmpty) ListasConfig.salvarTokenGitHub(token);
                if (token.isEmpty) {
                  setDialog(() => erro = 'Informe o token do GitHub.');
                  return;
                }

                final importado = ListasConfig.montarListaDeJson(
                  dados,
                  widget.tiposQuantidade,
                );
                Navigator.of(ctx).pop();
                widget.aoImportarJson(dados);

                if (!mounted) return;
                setState(() => _enviando = true);
                try {
                  await ListasConfig.salvarNoGitHub(
                    dono: 'lucffernands07',
                    repositorio: 'lista_decompras',
                    caminhoArquivo: 'lista_compras.json',
                    nomeLista: importado?.nomeLista ?? 'Lista de compras',
                    itens: (importado?.itens.isNotEmpty ?? false)
                        ? importado!.itens
                        : widget.itens,
                  );
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Lista aplicada e salva no GitHub.'),
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        e.toString().replaceFirst('Exception: ', ''),
                      ),
                    ),
                  );
                } finally {
                  if (mounted) setState(() => _enviando = false);
                }
              },
              child: const Text('CRIAR LISTA'),
            ),
          ],
        ),
      ),
    );
    ctrlJson.dispose();
    ctrlToken.dispose();
  }

  Widget _topico({
    required String chave,
    required IconData icone,
    required String titulo,
    required List<Widget> filhos,
  }) {
    final aberto = _abertos[chave] ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _abertos[chave] = !aberto),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 18),
            child: Row(
              children: [
                Icon(icone, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                Icon(aberto ? Icons.expand_less : Icons.expand_more, size: 24),
              ],
            ),
          ),
        ),
        if (aberto)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: filhos,
            ),
          ),
        const Divider(height: 1),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final categorias = <String>{
      for (final i in widget.itens)
        if (i.categoria.trim().isNotEmpty) i.categoria.trim().toUpperCase(),
    }.toList()
      ..sort();

    final tipoValido = widget.tiposQuantidade.contains(_tipoNovoItem)
        ? _tipoNovoItem
        : (widget.tiposQuantidade.isNotEmpty
            ? widget.tiposQuantidade.first
            : 'UN');

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        _topico(
          chave: 'aparencia',
          icone: Icons.contrast,
          titulo: 'APARÊNCIA E CONTA',
          filhos: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('TEMA ESCURO'),
              subtitle: Text(
                widget.temaEscuro ? 'ATIVADO' : 'TEMA CLARO ATIVO',
              ),
              value: widget.temaEscuro,
              onChanged: widget.aoMudarTema,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.aoForcarSincronizacao,
                    icon: const Icon(Icons.sync),
                    label: const Text('FORÇAR SINCRONIZAÇÃO'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _enviando ? null : _abrirDialogoJson,
                  icon: const Icon(Icons.data_object),
                  label: Text(_enviando ? 'ENVIANDO...' : 'ENVIAR JSON'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: widget.aoLogoff,
              icon: const Icon(Icons.logout),
              label: const Text('LOGOFF'),
            ),
          ],
        ),
        _topico(
          chave: 'tipos',
          icone: Icons.straighten,
          titulo: 'TIPOS DE QUANTIDADE',
          filhos: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: widget.controladorNovoTipo,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'NOVO TIPO (EX: CX, PCT)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: widget.aoAdicionarTipo,
                  child: const Text('ADICIONAR'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: widget.tiposQuantidade
                  .map((t) => Chip(label: Text(t.toUpperCase())))
                  .toList(),
            ),
          ],
        ),
        _topico(
          chave: 'categorias',
          icone: Icons.category_outlined,
          titulo: 'EDITAR CATEGORIAS',
          filhos: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrlCat,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'NOVA CATEGORIA',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    final cat = _ctrlCat.text.trim().toUpperCase();
                    if (cat.isEmpty) return;
                    widget.aoRenomearCategoria(cat, cat);
                    _ctrlCat.clear();
                  },
                  child: const Text('SALVAR'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...categorias.map(
              (cat) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(cat),
                trailing: IconButton(
                  icon: const Icon(Icons.edit, size: 18),
                  onPressed: () async {
                    final novo = await mostrarDialogoEditarCategoria(
                      context,
                      cat,
                    );
                    if (novo != null && novo.trim().isNotEmpty) {
                      widget.aoRenomearCategoria(cat, novo.trim().toUpperCase());
                    }
                  },
                ),
              ),
            ),
          ],
        ),
        _topico(
          chave: 'itens',
          icone: Icons.edit_note,
          titulo: 'EDITAR ITENS',
          filhos: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrlItem,
                    decoration: const InputDecoration(
                      labelText: 'NOME DO ITEM',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 96,
                  child: DropdownButtonFormField<String>(
                    value: tipoValido,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: widget.tiposQuantidade
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.toUpperCase()),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _tipoNovoItem = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrlCatItem,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'CATEGORIA DO ITEM',
                      hintText: 'GERAL',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    final nome = _ctrlItem.text.trim();
                    if (nome.isEmpty) return;
                    final cat = _ctrlCatItem.text.trim().toUpperCase();
                    widget.aoEditarItem(
                      Itens(
                        id: DateTime.now().microsecondsSinceEpoch.toString(),
                        nome: nome,
                        categoria: cat.isEmpty ? 'GERAL' : cat,
                        tipoQuantidade: tipoValido,
                        quantidade: 1,
                      ),
                      nome,
                      tipoValido,
                    );
                    _ctrlItem.clear();
                    _ctrlCatItem.clear();
                  },
                  child: const Text('ADICIONAR'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...widget.itens.map(
              (item) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(item.nome.toUpperCase()),
                subtitle: Text(
                  '${item.categoria.toUpperCase()} • ${item.quantidade} ${item.tipoQuantidade.toUpperCase()}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, size: 18),
                      onPressed: () async {
                        final res = await mostrarDialogoEditarItem(
                          context,
                          item,
                          widget.tiposQuantidade,
                        );
                        if (res != null) {
                          widget.aoEditarItem(item, res.$1, res.$2);
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: () => widget.aoRemoverItem(item),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
