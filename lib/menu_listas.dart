import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final void Function(Itens arrastado, Itens? alvo, String categoriaDestino)? aoReordenarItem;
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
    this.aoReordenarItem,
    required this.aoEditarItem,
  });

  @override
  State<MenuListas> createState() => _MenuListasState();
}

class _MenuListasState extends State<MenuListas> {
  static const _w = Color(0xFFFFFFFF), _g = Color(0xFFF4F4F5), _gEscuro = Color(0xFFD4D4D8), _b = Color(0xFFD4D4D8), _bEscuro = Color(0xFF71717A), _t = Color(0xFF52525B), _r = Color(0xFFDC2626);
  static final _emoji = RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}]', unicode: true);

  final _ctrlItem = TextEditingController(), _focoItem = FocusNode(), _scroll = ScrollController(), _listaKey = GlobalKey();
  TextEditingController? _ctrlCat;
  Timer? _autoScroll;
  final _exp = <String, bool>{}, _ordem = <String>[], _hist = <String>[];

  @override
  void dispose() {
    _autoScroll?.cancel();
    _scroll.dispose();
    _ctrlItem.dispose();
    _focoItem.dispose();
    super.dispose();
  }

  String _ch(String v) {
    final s = v.replaceAll(_emoji, '').trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
    return s.isEmpty ? 'GERAL' : s;
  }

  String _rot(String k) => widget.iconesCategorias[_ch(k)] ?? _ch(k);

  String _nome(String v) {
    final s = v.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (s.isEmpty) return '';
    final p = s.split(' ');
    return p.length > 1 ? p.map((e) => e.isEmpty ? e : '${e[0].toUpperCase()}${e.substring(1)}').join(' ') : s.toLowerCase();
  }

  void _atualizarAutoScroll(DragUpdateDetails d) {
    final box = _listaKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final topo = box.localToGlobal(Offset.zero).dy, base = topo + box.size.height, y = d.globalPosition.dy;
    final dir = y < topo + 48 ? -16.0 : (y >= base - 16 ? 16.0 : 0.0);
    _autoScroll?.cancel();
    if (dir == 0) return;
    _autoScroll = Timer.periodic(const Duration(milliseconds: 28), (_) {
      if (!_scroll.hasClients) return;
      _scroll.jumpTo((_scroll.offset + dir).clamp(0.0, _scroll.position.maxScrollExtent));
    });
  }

  void _pararAutoScroll() => _autoScroll?.cancel();

  InputDecoration _dec(String l, {String? h}) => InputDecoration(
        labelText: l, hintText: h, isDense: true, filled: true, fillColor: _g,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _b)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _b)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _r, width: 1.5)),
      );

  void _add() {
    final n = _nome(_ctrlItem.text);
    if (n.isEmpty) return;
    final raw = _ctrlCat?.text ?? '', k = _ch(raw);
    final tipo = widget.tiposQuantidade.contains(widget.tipoSelecionado) ? widget.tipoSelecionado : widget.tiposQuantidade.first;
    setState(() {
      _hist..removeWhere((e) => e.toLowerCase() == n.toLowerCase())..insert(0, n);
      if (_hist.length > 12) _hist.removeRange(12, _hist.length);
      _exp[k] = true;
      if (!_ordem.contains(k)) _ordem.add(k);
    });
    widget.aoAdicionarItem(nome: n, categoria: raw.trim().isEmpty ? 'GERAL' : raw, tipoQuantidade: tipo);
    _ctrlItem.clear();
  }

  Widget _card(Itens i, {Color fundo = _g, Color borda = _b}) => Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: borda)),
        child: CardItemLista(
          item: i, corFundo: fundo, corTextoSecundario: _t, corDestaque: _r,
          aoDiminuir: () => widget.aoAlterarQuantidade(i, -1),
          aoAumentar: () => widget.aoAlterarQuantidade(i, 1),
          aoRemover: () => widget.aoRemoverItem(i),
          aoEditar: () async {
            final res = await mostrarDialogoEditarItem(context, i, widget.tiposQuantidade);
            if (res != null && _nome(res.$1).isNotEmpty) widget.aoEditarItem(i, _nome(res.$1), res.$2);
          },
        ),
      );

  Widget _alvoSlot(Itens? alvo, String tit, {bool expandido = false}) => DragTarget<Itens>(
        onWillAcceptWithDetails: (d) => alvo == null || d.data.id != alvo.id,
        onAcceptWithDetails: (d) {
          _pararAutoScroll();
          widget.aoReordenarItem?.call(d.data, alvo, tit);
        },
        builder: (_, cand, __) {
          final ativo = cand.isNotEmpty;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            height: ativo ? 56 : (expandido ? 8 : 6),
            margin: EdgeInsets.only(bottom: ativo ? 6 : 2),
            decoration: ativo
                ? BoxDecoration(color: _r.withOpacity(0.10), borderRadius: BorderRadius.circular(10), border: Border.all(color: _r, width: 1.5))
                : null,
            alignment: Alignment.center,
            child: ativo ? const Text('Soltar aqui', style: TextStyle(color: _r, fontWeight: FontWeight.w700, fontSize: 12)) : null,
          );
        },
      );

  Widget _bloco(int idx, String k, List<Itens> lista) {
    final aberto = _exp[k] ?? false, tit = _rot(k);
    void alt() => setState(() => _exp[k] = !aberto);
    return DragTarget<Itens>(
      key: ValueKey('drag_cat_$k'),
      onWillAcceptWithDetails: (d) => _ch(d.data.categoria) != k,
      onAcceptWithDetails: (d) {
        _pararAutoScroll();
        setState(() => _exp[k] = true);
        widget.aoMoverItemCategoria(d.data, tit);
      },
      builder: (_, cand, __) => Container(
        color: cand.isNotEmpty ? _r.withOpacity(0.08) : Colors.transparent,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              ReorderableDragStartListener(index: idx, child: const Padding(padding: EdgeInsets.only(right: 8), child: Icon(Icons.drag_indicator, size: 18, color: _t))),
              Expanded(child: InkWell(onTap: alt, child: Text('$tit (${lista.length})', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 22, letterSpacing: 0.3)))),
              IconButton(
                onPressed: () async {
                  final raw = await mostrarDialogoEditarCategoria(context, tit);
                  if (raw == null) return;
                  final nk = _ch(raw);
                  if (nk == k && tit == raw.trim().toUpperCase()) return;
                  final e = _exp.remove(k) ?? false, pos = _ordem.indexOf(k);
                  setState(() {
                    _exp[nk] = e;
                    if (pos != -1) _ordem[pos] = nk;
                  });
                  widget.aoRenomearCategoria(k, raw);
                },
                visualDensity: VisualDensity.compact, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: const Icon(Icons.edit, size: 17, color: _t),
              ),
              IconButton(
                onPressed: alt, visualDensity: VisualDensity.compact, padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(aberto ? Icons.expand_less : Icons.expand_more, size: 20, color: aberto ? _r : _t),
              ),
            ]),
          ),
          if (aberto) ...[
            for (final i in lista) ...[
              _alvoSlot(i, tit),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: LongPressDraggable<Itens>(
                  data: i,
                  onDragStarted: () => HapticFeedback.mediumImpact(),
                  onDragUpdate: _atualizarAutoScroll,
                  onDragEnd: (_) => _pararAutoScroll(),
                  feedback: Material(elevation: 8, borderRadius: BorderRadius.circular(12), child: SizedBox(width: 290, child: _card(i, fundo: _gEscuro, borda: _bEscuro))),
                  childWhenDragging: Opacity(opacity: 0.45, child: _card(i, fundo: _gEscuro, borda: _bEscuro)),
                  child: _card(i),
                ),
              ),
            ],
            _alvoSlot(null, tit, expandido: true),
          ],
          const Divider(height: 1, color: _b),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final grupos = <String, List<Itens>>{};
    for (final i in widget.itens) {
      final k = _ch(i.categoria);
      grupos.putIfAbsent(k, () => []).add(i);
      _exp[k] ??= false;
    }
    _ordem.removeWhere((c) => !grupos.containsKey(c));
    for (final c in [...widget.ordemCategoriasSalva, ...grupos.keys]) {
      final k = _ch(c);
      if (grupos.containsKey(k) && !_ordem.contains(k)) _ordem.add(k);
    }
    final vistas = <String>{};
    final cats = [for (final c in [..._ordem, ...widget.itens.map((e) => e.categoria)]) if (vistas.add(_ch(c))) _rot(c)];
    final tipo = widget.tiposQuantidade.contains(widget.tipoSelecionado) ? widget.tipoSelecionado : widget.tiposQuantidade.first;

    return Column(children: [
      Container(
        color: _w, padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: TextField(controller: _ctrlItem, focusNode: _focoItem, textInputAction: TextInputAction.done, onSubmitted: (_) => _add(), decoration: _dec('Itens', h: 'Digite ou dite um item...'))),
            const SizedBox(width: 6),
            IconButton.outlined(
              onPressed: () {
                FocusScope.of(context).requestFocus(_focoItem);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Campo itens focado — use o microfone do teclado.'), duration: Duration(seconds: 2)));
              },
              style: IconButton.styleFrom(side: const BorderSide(color: _b), backgroundColor: _g, foregroundColor: _r, minimumSize: const Size(42, 42), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              icon: const Icon(Icons.mic, size: 20),
            ),
            const SizedBox(width: 6),
            FilledButton(
              onPressed: _add,
              style: FilledButton.styleFrom(backgroundColor: _r, foregroundColor: _w, minimumSize: const Size(42, 42), padding: const EdgeInsets.symmetric(horizontal: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: const Icon(Icons.add, size: 20),
            ),
          ]),
          if (_hist.isNotEmpty) ...[
            const SizedBox(height: 6),
            SizedBox(
              height: 30,
              child: ListView.separated(
                scrollDirection: Axis.horizontal, itemCount: _hist.length, separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) => ActionChip(
                  label: Text(_hist[i], style: const TextStyle(fontSize: 11, color: _t)), backgroundColor: _g, side: const BorderSide(color: _b), visualDensity: VisualDensity.compact,
                  onPressed: () => _ctrlItem.value = TextEditingValue(text: _hist[i], selection: TextSelection.collapsed(offset: _hist[i].length)),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: Autocomplete<String>(
                optionsBuilder: (v) {
                  final b = _ch(v.text);
                  if (v.text.trim().isEmpty) return cats;
                  return [...cats.where((c) => _ch(c).startsWith(b)), ...cats.where((c) => !_ch(c).startsWith(b) && _ch(c).contains(b))];
                },
                onSelected: (s) => _ctrlCat?.value = TextEditingValue(text: s, selection: TextSelection.collapsed(offset: s.length)),
                fieldViewBuilder: (_, ctrl, focus, onSub) {
                  _ctrlCat = ctrl;
                  return TextField(controller: ctrl, focusNode: focus, textCapitalization: TextCapitalization.characters, decoration: _dec('Categoria', h: 'GERAL'), onSubmitted: (_) => onSub());
                },
                optionsViewBuilder: (_, onSel, opts) => Align(
                  alignment: Alignment.topLeft,
                  child: Material(elevation: 4, borderRadius: BorderRadius.circular(10), color: _w, child: ConstrainedBox(constraints: const BoxConstraints(maxHeight: 200, maxWidth: 280), child: ListView(padding: EdgeInsets.zero, shrinkWrap: true, children: [for (final o in opts) ListTile(dense: true, title: Text(o, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)), onTap: () => onSel(o))]))),
                ),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(width: 96, child: DropdownButtonFormField<String>(isExpanded: true, value: tipo, decoration: _dec('Tipo'), items: [for (final t in widget.tiposQuantidade) DropdownMenuItem(value: t, child: Text(t, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)))], onChanged: (v) => v != null ? widget.aoMudarTipo(v) : null)),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            for (final (rot, ic, cor, e) in [('Ocultar todos', Icons.unfold_less, _t, false), ('Expandir todos', Icons.unfold_more, _r, true)]) ...[
              if (e) const SizedBox(width: 8),
              Expanded(child: OutlinedButton.icon(onPressed: () => setState(() { for (final c in _ordem) _exp[c] = e; }), style: OutlinedButton.styleFrom(foregroundColor: cor, backgroundColor: _g, side: const BorderSide(color: _b), padding: const EdgeInsets.symmetric(vertical: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))), icon: Icon(ic, size: 18), label: Text(rot, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)))),
            ],
          ]),
        ]),
      ),
      const Divider(height: 1, color: _b),
      Expanded(
        key: _listaKey,
        child: _ordem.isEmpty
            ? const Center(child: Text('Nenhum item na lista.\nAdicione pelo campo itens.', textAlign: TextAlign.center, style: TextStyle(color: _t)))
            : ReorderableListView.builder(
                scrollController: _scroll,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), buildDefaultDragHandles: false, itemCount: _ordem.length,
                onReorder: (oldI, newI) {
                  setState(() {
                    if (newI > oldI) newI -= 1;
                    _ordem.insert(newI, _ordem.removeAt(oldI));
                  });
                  widget.aoReordenarCategorias?.call(List<String>.from(_ordem));
                },
                itemBuilder: (_, i) => _bloco(i, _ordem[i], grupos[_ordem[i]]!),
              ),
      ),
    ]);
  }
}
