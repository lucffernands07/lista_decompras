import 'package:flutter/material.dart';
import 'dialogo_edit.dart';
import 'item_lista.dart';
import 'itens.dart';

class MenuListas extends StatefulWidget {
  final List<Itens> itens;
  final List<String> tiposQuantidade;
  final String tipoSelecionado;
  final ValueChanged<String> aoMudarTipo;
  final void Function({required String nome, required String categoria, required String tipoQuantidade}) aoAdicionarItem;
  final void Function(Itens item, double delta) aoAlterarQuantidade;
  final ValueChanged<Itens> aoRemoverItem;
  final void Function(String categoriaAntiga, String categoriaNova) aoRenomearCategoria;
  final void Function(Itens item, String novaCategoria) aoMoverItemCategoria;
  final void Function(Itens item, String novoNome, String novoTipoQuantidade) aoEditarItem;

  const MenuListas({
    super.key,
    required this.itens,
    required this.tiposQuantidade,
    required this.tipoSelecionado,
    required this.aoMudarTipo,
    required this.aoAdicionarItem,
    required this.aoAlterarQuantidade,
    required this.aoRemoverItem,
    required this.aoRenomearCategoria,
    required this.aoMoverItemCategoria,
    required this.aoEditarItem,
  });

  @override
  State<MenuListas> createState() => _MenuListasState();
}

class _MenuListasState extends State<MenuListas> {
  static const _branco = Color(0xFFFFFFFF);
  static const _cinza = Color(0xFFF4F4F5);
  static const _borda = Color(0xFFD4D4D8);
  static const _texto = Color(0xFF52525B);
  static const _vermelho = Color(0xFFDC2626);

  final _ctrlItem = TextEditingController();
  final _focoItem = FocusNode();
  TextEditingController? _ctrlCatAuto;
  final Map<String, bool> _expandidas = {};
  final List<String> _ordemCats = [];
  final List<String> _histItens = [];

  @override
  void dispose() {
    _ctrlItem.dispose();
    _focoItem.dispose();
    super.dispose();
  }

  String _normCat(String v) {
    final s = v
        .replaceAll(RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}]', unicode: true), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ')
        .toUpperCase();
    return s.isEmpty ? 'GERAL' : s;
  }

  String _fmtNome(String bruto) {
    final s = bruto.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (s.isEmpty) return '';
    final p = s.split(' ');
    return p.length > 1 ? p.map((e) => e.isEmpty ? e : '${e[0].toUpperCase()}${e.substring(1)}').join(' ') : s.toLowerCase();
  }

  List<String> _catsUnicas() {
    final vistas = <String>{};
    return [
      for (final c in [..._ordemCats, ...widget.itens.map((e) => e.categoria)])
        if (vistas.add(_normCat(c))) _normCat(c),
    ];
  }

  void _enviarItem() {
    final nome = _fmtNome(_ctrlItem.text);
    if (nome.isEmpty) return;
    final cat = _normCat(_ctrlCatAuto?.text ?? '');
    final tipo = widget.tiposQuantidade.contains(widget.tipoSelecionado) ? widget.tipoSelecionado : widget.tiposQuantidade.first;

    setState(() {
      _histItens
        ..removeWhere((e) => e.toLowerCase() == nome.toLowerCase())
        ..insert(0, nome);
      if (_histItens.length > 12) _histItens.removeRange(12, _histItens.length);
      _expandidas[cat] = true;
      if (!_ordemCats.contains(cat)) _ordemCats.add(cat);
    });

    widget.aoAdicionarItem(nome: nome, categoria: cat, tipoQuantidade: tipo);
    _ctrlItem.clear();
  }

  Future<void> _editarCat(String atual) async {
    final novoRaw = await mostrarDialogoEditarCategoria(context, atual);
    if (novoRaw == null) return;
    final novo = _normCat(novoRaw);
    if (novo == atual) return;
    final exp = _expandidas.remove(atual) ?? true;
    final idx = _ordemCats.indexOf(atual);
    setState(() {
      _expandidas[novo] = exp;
      if (idx != -1) _ordemCats[idx] = novo;
    });
    widget.aoRenomearCategoria(atual, novo);
  }

  InputDecoration _dec(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        isDense: true,
        filled: true,
        fillColor: _cinza,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _borda)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _borda)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _vermelho, width: 1.5)),
      );

  Widget _autocompleteCat() {
    final cats = _catsUnicas();
    return Autocomplete<String>(
      optionsBuilder: (v) {
        final b = _normCat(v.text);
        if (v.text.trim().isEmpty) return cats;
        return [
          ...cats.where((c) => c.startsWith(b)),
          ...cats.where((c) => !c.startsWith(b) && c.contains(b)),
        ];
      },
      onSelected: (s) => _ctrlCatAuto?.value = TextEditingValue(text: s, selection: TextSelection.collapsed(offset: s.length)),
      fieldViewBuilder: (ctx, ctrl, focus, onSubmit) {
        _ctrlCatAuto = ctrl;
        return TextField(
          controller: ctrl,
          focusNode: focus,
          textCapitalization: TextCapitalization.characters,
          decoration: _dec('Categoria', hint: 'GERAL'),
          onSubmitted: (_) => onSubmit(),
        );
      },
      optionsViewBuilder: (ctx, onSelect, opts) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(10),
          color: _branco,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 200, maxWidth: 280),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final o in opts)
                  ListTile(dense: true, title: Text(o, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)), onTap: () => onSelect(o)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cabecalho() {
    final tipoAtual = widget.tiposQuantidade.contains(widget.tipoSelecionado) ? widget.tipoSelecionado : widget.tiposQuantidade.first;
    return Container(
      color: _branco,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: TextField(controller: _ctrlItem, focusNode: _focoItem, textInputAction: TextInputAction.done, onSubmitted: (_) => _enviarItem(), decoration: _dec('Itens', hint: 'Digite ou dite um item...'))),
              const SizedBox(width: 6),
              IconButton.outlined(
                onPressed: () {
                  FocusScope.of(context).requestFocus(_focoItem);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Campo itens focado — use o microfone do teclado.'), duration: Duration(seconds: 2)));
                },
                style: IconButton.styleFrom(side: const BorderSide(color: _borda), backgroundColor: _cinza, foregroundColor: _vermelho, minimumSize: const Size(42, 42), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                icon: const Icon(Icons.mic, size: 20),
              ),
              const SizedBox(width: 6),
              FilledButton(
                onPressed: _enviarItem,
                style: FilledButton.styleFrom(backgroundColor: _vermelho, foregroundColor: _branco, minimumSize: const Size(42, 42), padding: const EdgeInsets.symmetric(horizontal: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                child: const Icon(Icons.add, size: 20),
              ),
            ],
          ),
          if (_histItens.isNotEmpty) ...[
            const SizedBox(height: 6),
            SizedBox(
              height: 30,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _histItens.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) => ActionChip(
                  label: Text(_histItens[i], style: const TextStyle(fontSize: 11, color: _texto)),
                  backgroundColor: _cinza,
                  side: const BorderSide(color: _borda),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _ctrlItem.value = TextEditingValue(text: _histItens[i], selection: TextSelection.collapsed(offset: _histItens[i].length)),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _autocompleteCat()),
              const SizedBox(width: 6),
              SizedBox(
                width: 96,
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: tipoAtual,
                  decoration: _dec('Tipo'),
                  items: [for (final t in widget.tiposQuantidade) DropdownMenuItem(value: t, child: Text(t, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)))],
                  onChanged: (v) {
                    if (v != null) widget.aoMudarTipo(v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final (rot, ic, cor, exp) in [
                ('Ocultar todos', Icons.unfold_less, _texto, false),
                ('Expandir todos', Icons.unfold_more, _vermelho, true),
              ]) ...[
                if (exp) const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() {
                      for (final c in _ordemCats) _expandidas[c] = exp;
                    }),
                    style: OutlinedButton.styleFrom(foregroundColor: cor, backgroundColor: _cinza, side: const BorderSide(color: _borda), padding: const EdgeInsets.symmetric(vertical: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    icon: Icon(ic, size: 18),
                    label: Text(rot, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _blocoCategoria(int index, String cat, List<Itens> listaCat) {
    final expandida = _expandidas[cat] ?? true;
    void alternar() => setState(() => _expandidas[cat] = !expandida);

    return DragTarget<Itens>(
      key: ValueKey('drag_cat_$cat'),
      onWillAccept: (item) => item != null && _normCat(item.categoria) != cat,
      onAccept: (item) {
        setState(() => _expandidas[cat] = true);
        widget.aoMoverItemCategoria(item, cat);
      },
      builder: (_, cand, __) => Container(
        color: cand.isNotEmpty ? _vermelho.withOpacity(0.06) : Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  ReorderableDragStartListener(index: index, child: const Padding(padding: EdgeInsets.only(right: 8), child: Icon(Icons.drag_indicator, size: 18, color: _texto))),
                  Expanded(child: InkWell(onTap: alternar, child: Text('$cat (${listaCat.length})', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 22, letterSpacing: 0.3)))),
                  IconButton(onPressed: () => _editarCat(cat), visualDensity: VisualDensity.compact, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 32, minHeight: 32), icon: const Icon(Icons.edit, size: 17, color: _texto)),
                  IconButton(onPressed: alternar, visualDensity: VisualDensity.compact, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 32, minHeight: 32), icon: Icon(expandida ? Icons.expand_less : Icons.expand_more, size: 20, color: expandida ? _vermelho : _texto)),
                ],
              ),
            ),
            if (expandida)
              for (final item in listaCat)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: LongPressDraggable<Itens>(
                    data: item,
                    feedback: Material(
                      elevation: 4,
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(width: 280, child: CardItemLista(item: item, corFundo: _cinza, corTextoSecundario: _texto, corDestaque: _vermelho, aoDiminuir: () => widget.aoAlterarQuantidade(item, -1), aoAumentar: () => widget.aoAlterarQuantidade(item, 1), aoEditar: () {}, aoRemover: () => widget.aoRemoverItem(item))),
                    ),
                    childWhenDragging: Opacity(
                      opacity: 0.4,
                      child: CardItemLista(item: item, corFundo: _cinza, corTextoSecundario: _texto, corDestaque: _vermelho, aoDiminuir: () => widget.aoAlterarQuantidade(item, -1), aoAumentar: () => widget.aoAlterarQuantidade(item, 1), aoEditar: () {}, aoRemover: () => widget.aoRemoverItem(item)),
                    ),
                    child: CardItemLista(
                      item: item,
                      corFundo: _cinza,
                      corTextoSecundario: _texto,
                      corDestaque: _vermelho,
                      aoDiminuir: () => widget.aoAlterarQuantidade(item, -1),
                      aoAumentar: () => widget.aoAlterarQuantidade(item, 1),
                      aoEditar: () async {
                        final res = await mostrarDialogoEditarItem(context, item, widget.tiposQuantidade);
                        if (res != null && _fmtNome(res.$1).isNotEmpty) widget.aoEditarItem(item, _fmtNome(res.$1), res.$2);
                      },
                      aoRemover: () => widget.aoRemoverItem(item),
                    ),
                  ),
                ),
            const Divider(height: 1, color: _borda),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final agrupados = <String, List<Itens>>{};
    for (final item in widget.itens) {
      final cat = _normCat(item.categoria);
      agrupados.putIfAbsent(cat, () => []).add(item);
      _expandidas.putIfAbsent(cat, () => true);
    }

    _ordemCats.removeWhere((c) => !agrupados.containsKey(c));
    for (final c in agrupados.keys) {
      if (!_ordemCats.contains(c)) _ordemCats.add(c);
    }

    return Column(
      children: [
        _cabecalho(),
        const Divider(height: 1, color: _borda),
        Expanded(
          child: _ordemCats.isEmpty
              ? const Center(child: Text('Nenhum item na lista.\nAdicione pelo campo itens.', textAlign: TextAlign.center, style: TextStyle(color: _texto)))
              : ReorderableListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  buildDefaultDragHandles: false,
                  itemCount: _ordemCats.length,
                  onReorder: (oldIndex, newIndex) => setState(() {
                    if (newIndex > oldIndex) newIndex -= 1;
                    _ordemCats.insert(newIndex, _ordemCats.removeAt(oldIndex));
                  }),
                  itemBuilder: (_, i) => _blocoCategoria(i, _ordemCats[i], agrupados[_ordemCats[i]]!),
                ),
        ),
      ],
    );
  }
}
