import 'dart:convert';
import 'package:flutter/material.dart';
import 'dialogo_edit.dart';
import 'itens.dart';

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
  final TextEditingController _controladorNovaCategoria = TextEditingController();
  final TextEditingController _controladorNovoItem = TextEditingController();
  final TextEditingController _controladorCatNovoItem = TextEditingController();
  final Map<String, bool> _topicosAbertos = {
    'aparencia': false,
    'tipos': false,
    'categorias': false,
    'itens': false,
  };
  String _tipoNovoItem = '';

  @override
  void initState() {
    super.initState();
    _tipoNovoItem = widget.tiposQuantidade.isNotEmpty
        ? widget.tiposQuantidade.first
        : 'UN';
  }

  @override
  void dispose() {
    _controladorNovaCategoria.dispose();
    _controladorNovoItem.dispose();
    _controladorCatNovoItem.dispose();
    super.dispose();
  }

  Future<void> _abrirDialogoJson() async {
    final controladorJson = TextEditingController();
    String? erroJson;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('ENVIAR JSON'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'JSON COM NOME DA LISTA, CATEGORIAS, ITENS E QUANTIDADES:',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: controladorJson,
                  maxLines: 8,
                  decoration: InputDecoration(
                    hintText:
                        '{"nomeLista":"Compras da Semana","categorias":{"MISTURA":[{"nome":"ovo","quantidade":1,"tipo":"KG"}]}}',
                    errorText: erroJson,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('CANCELAR'),
            ),
            FilledButton(
              onPressed: () {
                try {
                  final decoded = jsonDecode(controladorJson.text.trim());
                  if (decoded is! Map<String, dynamic>) {
                    setDialogState(() {
                      erroJson = 'O JSON precisa ser um objeto válido.';
                    });
                    return;
                  }
                  Navigator.of(context).pop();
                  widget.aoImportarJson(decoded);
                } catch (_) {
                  setDialogState(() {
                    erroJson = 'JSON inválido. Verifique aspas e chaves.';
                  });
                }
              },
              child: const Text('CRIAR LISTA'),
            ),
          ],
        ),
      ),
    );
    controladorJson.dispose();
  }

  Future<void> _renomearCat(String atual) async {
    final novo = await mostrarDialogoEditarCategoria(context, atual);
    if (novo != null && novo.trim().isNotEmpty) {
      widget.aoRenomearCategoria(atual, novo.trim().toUpperCase());
    }
  }

  Future<void> _editarItemDialogo(Itens item) async {
    final res = await mostrarDialogoEditarItem(
      context,
      item,
      widget.tiposQuantidade,
    );
    if (res != null) {
      widget.aoEditarItem(item, res.$1, res.$2);
    }
  }

  Widget _construirTopico({
    required String chave,
    required IconData icone,
    required String tituloMaiusculo,
    required List<Widget> filhos,
  }) {
    final aberto = _topicosAbertos[chave] ?? false;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _topicosAbertos[chave] = !aberto),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              child: Row(
                children: [
                  Icon(icone, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      tituloMaiusculo.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  Icon(
                    aberto ? Icons.expand_less : Icons.expand_more,
                    size: 24,
                  ),
                ],
              ),
            ),
          ),
          if (aberto) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: filhos,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categorias = <String>{};
    for (final item in widget.itens) {
      final c = item.categoria.trim().toUpperCase();
      if (c.isNotEmpty) categorias.add(c);
    }
    final listaCategorias = categorias.toList()..sort();
    final tipoValido = widget.tiposQuantidade.contains(_tipoNovoItem)
        ? _tipoNovoItem
        : (widget.tiposQuantidade.isNotEmpty
            ? widget.tiposQuantidade.first
            : 'UN');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _construirTopico(
          chave: 'aparencia',
          icone: Icons.contrast,
          tituloMaiusculo: 'APARÊNCIA E CONTA',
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
                  onPressed: _abrirDialogoJson,
                  icon: const Icon(Icons.data_object),
                  label: const Text('ENVIAR JSON'),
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
        _construirTopico(
          chave: 'tipos',
          icone: Icons.straighten,
          tituloMaiusculo: 'TIPOS DE QUANTIDADE',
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
        _construirTopico(
          chave: 'categorias',
          icone: Icons.category_outlined,
          tituloMaiusculo: 'EDITAR CATEGORIAS',
          filhos: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controladorNovaCategoria,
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
                    final cat = _controladorNovaCategoria.text.trim().toUpperCase();
                    if (cat.isEmpty) return;
                    widget.aoRenomearCategoria(cat, cat);
                    _controladorNovaCategoria.clear();
                  },
                  child: const Text('SALVAR'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...listaCategorias.map(
              (cat) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(cat.toUpperCase()),
                trailing: IconButton(
                  icon: const Icon(Icons.edit, size: 18),
                  onPressed: () => _renomearCat(cat),
                ),
              ),
            ),
          ],
        ),
        _construirTopico(
          chave: 'itens',
          icone: Icons.edit_note,
          tituloMaiusculo: 'EDITAR ITENS',
          filhos: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controladorNovoItem,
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
                    controller: _controladorCatNovoItem,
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
                    final nome = _controladorNovoItem.text.trim();
                    if (nome.isEmpty) return;
                    final cat = _controladorCatNovoItem.text.trim().toUpperCase();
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
                    _controladorNovoItem.clear();
                    _controladorCatNovoItem.clear();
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
                      onPressed: () => _editarItemDialogo(item),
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
