import 'package:flutter/material.dart';
import 'dialogo_edit.dart';
import 'item_lista.dart';
import 'itens.dart';

class MenuListas extends StatefulWidget {
  final List<Itens> itens;
  final Map<String, String> iconesCategorias;
  final List<String> ordemCategoriasSalva;
  final ValueChanged<List<String>>? aoReordenarCategorias;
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
    this.iconesCategorias = const {},
    this.ordemCategoriasSalva = const [],
    this.aoReordenarCategorias,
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
  static const _branco = Color(0xFFFFFFFF), _cinza = Color(0xFFF4F4F5), _borda = Color(0xFFD4D4D8), _texto = Color(0xFF52525B), _vermelho = Color(0xFFDC2626);
  static final _regexEmoji = RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}]', unicode: true);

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

  String _chaveCat(String v) {
    final s = v.replaceAll(_regexEmoji, '').trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
    return s.isEmpty ? 'GERAL' : s;
  }

  String _rotuloCat(String chave) => widget.iconesCategorias[_chaveCat(chave)] ?? _chaveCat(chave);

  String _fmtNome(String bruto) {
    final s = bruto.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (s.isEmpty) return '';
    final p = s.split(' ');
    return p.length > 1 ? p.map((e) => e.isEmpty ? e : '${e[0].toUpperCase()}${e.substring(1)}').join(' ') : s.toLowerCase();
  }

  List<String> _catsUnicas() {
    final vistas = <String>{};
    return [for (final c in [..._ordemCats, ...widget.itens.map((e) => e.categoria)]) if (vistas.add(_chaveCat(c))) _rotuloCat(c)];
  }

  void _enviarItem() {
    final nome = _fmtNome(_ctrlItem.text);
    if (nome.isEmpty) return;
    final textoCat = _ctrlCatAuto?.text ?? '';
    final chave = _chaveCat(textoCat);
    final tipo = widget.tiposQuantidade.contains(widget.tipoSelecionado) ? widget.tipoSelecionado : widget.tiposQuantidade.first;

    setState(() {
      _histItens
        ..removeWhere((e) => e.toLowerCase() == nome.toLowerCase())
        ..insert(0, nome);
      if (_histItens.length > 12) _histItens.removeRange(12, _histItens.length);
      _expandidas[chave] = true;
      if (!_ordemCats.contains(chave)) _ordemCats.add(chave);
    });

    widget.aoAdicionarItem(nome: nome, categoria: textoCat.trim().isEmpty ? 'GERAL' : textoCat, tipoQuantidade: tipo);
    _ctrlItem.clear();
  }

  Future<void> _editarCat(String chaveAtual) async {
    final novoRaw = await mostrarDialogoEditarCategoria(context, _rotuloCat(chaveAtual));
    if (novoRaw == null) return;
    final chNova = _chaveCat(novoRaw);
    if (chNova == chaveAtual && _rotuloCat(chaveAtual) == novoRaw.trim().toUpperCase()) return;
    final exp = _expandidas.remove(chaveAtual) ?? false;
    final idx = _ordemCats.indexOf(chaveAtual);
    setState(() {
      _expandidas[chNova] = exp;
      if (idx != -1) _ordemCats[idx] = chNova;
    });
    widget.aoRenomearCategoria(chaveAtual, novoRaw);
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
        final b = _chaveCat(v.text);
        if (v.text.trim().isEmpty) return cats;
        return [...cats.where((c) => _chaveCat(c).startsWith(b)), ...cats.where((c) => !_chaveCat(c).startsWith(b) && _chaveCat(c).contains(b))];
      },
      onSelected: (s) => _ctrlCatAuto?.value = TextEditingValue(text: s, selection: TextSelection.collapsed(offset: s.length)),
      fieldViewBuilder: (ctx, ctrl, focus, onSubmit) {
        _ctrlCatAuto = ctrl;
        return TextField(controller: ctrl, focusNode: focus, textCapitalization: TextCapitalization.characters, decoration: _dec('Categoria', hint: 'GERAL'), onSubmitted: (_) => onSubmit());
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
              children: [for (final o in opts) ListTile(dense: true, title: Text(o, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)), onTap: () => onSelect(o))],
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
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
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
        ]),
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
        Row(children: [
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
        ]),
        const SizedBox(height: 8),
        Row(children: [
          for (final (rot, ic, cor, exp) in [('Ocultar todos', Icons.unfold_less, _texto, false), ('Expandir todos', Icons.unfold_more, _vermelho, true)]) ...[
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
        ]),
      ]),
    );
  }

  Widget _blocoCategoria(int index, String chave, List<Itens> listaCat) {
    final expandida = _expandidas[chave] ?? false;
    void alternar() => setState(() => _expandidas[chave] = !expandida);
    final titulo = _rotuloCat(chave);

    return DragTarget<Itens>(
      key: ValueKey('drag_cat_$chave'),
      onWillAccept: (item) => item != null && _chaveCat(item.categoria) != chave,
      onAccept: (item) {
        setState(() => _expandidas[chave] = true);
        widget.aoMoverItemCategoria(item, titulo);
      },
      builder: (_, cand, __) => Container(
        color: cand.isNotEmpty ? _vermelho.withOpacity(0.06) : Colors.transparent,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              ReorderableDragStartListener(index: index, child: const Padding(padding: EdgeInsets.only(right: 8), child: Icon(Icons.drag_indicator, size: 18, color: _texto))),
              Expanded(child: InkWell(onTap: alternar, child: Text('$titulo (${listaCat.length})', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 22, letterSpacing: 0.3)))),
              IconButton(onPressed: () => _editarCat(chave), visualDensity: VisualDensity.compact, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 32, minHeight: 32), icon: const Icon(Icons.edit, size: 17, color: _texto)),
              IconButton(onPressed: alternar, visualDensity: VisualDensity.compact, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 32, minHeight: 32), icon: Icon(expandida ? Icons.expand_less : Icons.expand_more, size: 20, color: expandida ? _vermelho : _texto)),
            ]),
          ),
          if (expandida)
            for (final item in listaCat)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: LongPressDraggable<Itens>(
                  data: item,
                  feedback: Material(elevation: 4, borderRadius: BorderRadius.circular(8), child: SizedBox(width: 280, child: CardItemLista(item: item, corFundo: _cinza, corTextoSecundario: _texto, corDestaque: _vermelho, aoDiminuir: () => widget.aoAlterarQuantidade(item, -1), aoAumentar: () => widget.aoAlterarQuantidade(item, 1), aoEditar: () {}, aoRemover: () => widget.aoRemoverItem(item)))),
                  childWhenDragging: Opacity(opacity: 0.4, child: CardItemLista(item: item, corFundo: _cinza, corTextoSecundario: _texto, corDestaque: _vermelho, aoDiminuir: () => widget.aoAlterarQuantidade(item, -1), aoAumentar: () => widget.aoAlterarQuantidade(item, 1), aoEditar: () {}, aoRemover: () => widget.aoRemoverItem(item))),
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
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final agrupados = <String, List<Itens>>{};
    for (final item in widget.itens) {
      final chave = _chaveCat(item.categoria);
      agrupados.putIfAbsent(chave, () => []).add(item);
      _expandidas[chave] ??= false;
    }

    _ordemCats.removeWhere((c) => !agrupados.containsKey(c));
    for (final c in widget.ordemCategoriasSalva) {
      final ch = _chaveCat(c);
      if (agrupados.containsKey(ch) && !_ordemCats.contains(ch)) _ordemCats.add(ch);
    }
    for (final c in agrupados.keys) {
      if (!_ordemCats.contains(c)) _ordemCats.add(c);
    }

    return Column(children: [
      _cabecalho(),
      const Divider(height: 1, color: _borda),
      Expanded(
        child: _ordemCats.isEmpty
            ? const Center(child: Text('Nenhum item na lista.\nAdicione pelo campo itens.', textAlign: TextAlign.center, style: TextStyle(color: _texto)))
            : ReorderableListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                buildDefaultDragHandles: false,
                itemCount: _ordemCats.length,
                onReorder: (oldIndex, newIndex) {
                  setState(() {
                    if (newIndex > oldIndex) newIndex -= 1;
                    _ordemCats.insert(newIndex, _ordemCats.removeAt(oldIndex));
                  });
                  widget.aoReordenarCategorias?.call(List<String>.from(_ordemCats));
                },
                itemBuilder: (_, i) => _blocoCategoria(i, _ordemCats[i], agrupados[_ordemCats[i]]!),
              ),
      ),
    ]);
  }
}
