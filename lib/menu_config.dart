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
          title: const Text('Enviar JSON'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'JSON com nome da lista, categorias, itens e quantidades:',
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
              child: const Text('Cancelar'),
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
              child: const Text('Criar lista'),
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
        const Text(
          'Aparência e conta',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          title: const Text('Tema escuro'),
          subtitle: Text(widget.temaEscuro ? 'Ativado' : 'Tema claro ativo'),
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
                label: const Text('Forçar sincronização'),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _abrirDialogoJson,
              icon: const Icon(Icons.data_object),
              label: const Text('Enviar JSON'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: widget.aoLogoff,
          icon: const Icon(Icons.logout),
          label: const Text('Logoff'),
        ),
        const Divider(height: 28),
        const Text(
          'Tipos de quantidade',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: widget.controladorNovoTipo,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Novo tipo (ex: CX, PCT)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: widget.aoAdicionarTipo,
              child: const Text('Adicionar'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: widget.tiposQuantidade
              .map((t) => Chip(label: Text(t)))
              .toList(),
        ),
        const Divider(height: 28),
        const Text(
          'Editar categorias',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controladorNovaCategoria,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Nova categoria',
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
              child: const Text('Salvar'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...listaCategorias.map(
          (cat) => ListTile(
            dense: true,
            title: Text(cat),
            trailing: IconButton(
              icon: const Icon(Icons.edit, size: 18),
              onPressed: () => _renomearCat(cat),
            ),
          ),
        ),
        const Divider(height: 28),
        const Text(
          'Editar itens',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controladorNovoItem,
                decoration: const InputDecoration(
                  labelText: 'Nome do item',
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
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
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
                  labelText: 'Categoria do item',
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
              child: const Text('Adicionar'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...widget.itens.map(
          (item) => ListTile(
            dense: true,
            title: Text(item.nome),
            subtitle: Text(
              '${item.categoria.toUpperCase()} • ${item.quantidade} ${item.tipoQuantidade}',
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
    );
  }
}
