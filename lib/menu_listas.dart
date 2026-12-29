import 'package:flutter/material.dart';
import 'dialogo_edit.dart';
import 'item_lista.dart';
import 'itens.dart';

class MenuListas extends StatefulWidget {
  final List<Itens> itens;
  final List<String> tiposQuantidade;
  final String tipoSelecionado;
  final ValueChanged<String> aoMudarTipo;
  final void Function({
    required String nome,
    required String categoria,
    required String tipoQuantidade,
  }) aoAdicionarItem;
  final void Function(Itens item, double delta) aoAlterarQuantidade;
  final ValueChanged<Itens> aoRemoverItem;
  final void Function(String categoriaAntiga, String categoriaNova)
      aoRenomearCategoria;
  final void Function(Itens item, String novaCategoria) aoMoverItemCategoria;
  final void Function(
    Itens item,
    String novoNome,
    String novoTipoQuantidade,
  ) aoEditarItem;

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
  final _ctrlItem = TextEditingController();
  final _ctrlCat = TextEditingController();
  final _focoItem = FocusNode();
  final Map<String, bool> _expandidas = {};
  final List<String> _ordemCats = [];
  final List<String> _histItens = [];

  static const _branco = Color(0xFFFFFFFF);
  static const _cinzaClaro = Color(0xFFF4F4F5);
  static const _cinzaBorda = Color(0xFFD4D4D8);
  static const _cinzaTexto = Color(0xFF52525B);
  static const _vermelho = Color(0xFFDC2626);

  @override
  void dispose() {
    _ctrlItem.dispose();
    _ctrlCat.dispose();
    _focoItem.dispose();
    super.dispose();
  }

  String _normalizarCat(String valor) {
    final semEmojis = valor.replaceAll(
      RegExp(
        r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}]',
        unicode: true,
      ),
      '',
    );
    final limpa = semEmojis.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
    return limpa.isEmpty ? 'GERAL' : limpa;
  }

  String _formatarNome(String bruto) {
    final limpo = bruto.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (limpo.isEmpty) return '';
    final partes = limpo.split(' ');
    if (partes.length > 1) {
      return partes
          .map((p) => p.isEmpty ? p : '${p[0].toUpperCase()}${p.substring(1)}')
          .join(' ');
    }
    return limpo.toLowerCase();
  }

  void _definirTexto(TextEditingController ctrl, String texto) {
    setState(() {
      ctrl.text = texto;
      ctrl.selection = TextSelection.collapsed(offset: texto.length);
    });
  }

  void _setTodas(bool expandida) {
    setState(() {
      for (final c in _ordemCats) {
        _expandidas[c] = expandida;
      }
    });
  }

  List<String> _categoriasDisponiveis() {
    final vistas = <String>{};
    final resultado = <String>[];
    for (final c in _ordemCats) {
      final norm = _normalizarCat(c);
      if (vistas.add(norm)) resultado.add(norm);
    }
    for (final item in widget.itens) {
      final norm = _normalizarCat(item.categoria);
      if (vistas.add(norm)) resultado.add(norm);
    }
    return resultado;
  }

  void _enviarItem() {
    final nome = _formatarNome(_ctrlItem.text);
    if (nome.isEmpty) return;
    final cat = _normalizarCat(_ctrlCat.text);
    final tipo = widget.tiposQuantidade.contains(widget.tipoSelecionado)
        ? widget.tipoSelecionado
        : widget.tiposQuantidade.first;

    setState(() {
      _histItens.removeWhere((e) => e.toLowerCase() == nome.toLowerCase());
      _histItens.insert(0, nome);
      if (_histItens.length > 12) _histItens.removeRange(12, _histItens.length);
      _expandidas[cat] = true;
      if (!_ordemCats.contains(cat)) _ordemCats.add(cat);
    });

    widget.aoAdicionarItem(nome: nome, categoria: cat, tipoQuantidade: tipo);
    _ctrlItem.clear();
  }

  void _microfone() {
    FocusScope.of(context).requestFocus(_focoItem);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Campo itens focado — use o microfone do teclado.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _editarCat(String atual) async {
    final novoRaw = await mostrarDialogoEditarCategoria(context, atual);
    if (novoRaw == null) return;
    final novo = _normalizarCat(novoRaw);
    if (novo.isEmpty || novo == atual) return;
    final exp = _expandidas.remove(atual) ?? true;
    final idx = _ordemCats.indexOf(atual);
    setState(() {
      _expandidas[novo] = exp;
      if (idx != -1) _ordemCats[idx] = novo;
    });
    widget.aoRenomearCategoria(atual, novo);
  }

  Future<void> _editarItem(Itens item) async {
    final res = await mostrarDialogoEditarItem(
      context,
      item,
      widget.tiposQuantidade,
    );
    if (res == null) return;
    final nome = _formatarNome(res.$1);
    if (nome.isNotEmpty) widget.aoEditarItem(item, nome, res.$2);
  }

  InputDecoration _decoracao(String label, {String? hint}) {
    final borda = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: _cinzaBorda),
    );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      isDense: true,
      filled: true,
      fillColor: _cinzaClaro,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      border: borda,
      enabledBorder: borda,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _vermelho, width: 1.5),
      ),
    );
  }

  Widget _campoCategoriaAutocomplete() {
    final categorias = _categoriasDisponiveis();

    return Autocomplete<String>(
      optionsBuilder: (TextEditingValue valor) {
        final busca = _normalizarCat(valor.text);
        if (valor.text.trim().isEmpty) return categorias;
        final iniciais = categorias.where((c) => c.startsWith(busca)).toList();
        final trechos = categorias
            .where((c) => !c.startsWith(busca) && c.contains(busca))
            .toList();
        return [...iniciais, ...trechos];
      },
      onSelected: (selecionada) {
        _definirTexto(_ctrlCat, selecionada);
      },
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
        if (controller.text != _ctrlCat.text) {
          controller.value = _ctrlCat.value;
        }
        return TextField(
          controller: controller,
          focusNode: focusNode,
          textCapitalization: TextCapitalization.characters,
          decoration: _decoracao('Categoria', hint: 'GERAL'),
          onChanged: (texto) {
            _ctrlCat.value = controller.value;
          },
          onSubmitted: (_) => onFieldSubmitted(),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        final lista = options.toList();
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(10),
            color: _branco,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200, maxWidth: 280),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: lista.length,
                itemBuilder: (_, i) {
                  final opcao = lista[i];
                  return ListTile(
                    dense: true,
                    title: Text(
                      opcao,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    onTap: () => onSelected(opcao),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _botaoAcaoTodos({
    required String rotulo,
    required IconData icone,
    required Color cor,
    required VoidCallback onPressed,
  }) {
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: cor,
          backgroundColor: _cinzaClaro,
          side: const BorderSide(color: _cinzaBorda),
          padding: const EdgeInsets.symmetric(vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        icon: Icon(icone, size: 18),
        label: Text(
          rotulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ),
    );
  }

  Widget _cabecalho() {
    final tipoAtual = widget.tiposQuantidade.contains(widget.tipoSelecionado)
        ? widget.tipoSelecionado
        : widget.tiposQuantidade.first;

    return Container(
      color: _branco,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrlItem,
                  focusNode: _focoItem,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _enviarItem(),
                  decoration: _decoracao(
                    'Itens',
                    hint: 'Digite ou dite um item...',
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.outlined(
                onPressed: _microfone,
                tooltip: 'Adicionar por microfone',
                style: IconButton.styleFrom(
                  side: const BorderSide(color: _cinzaBorda),
                  backgroundColor: _cinzaClaro,
                  foregroundColor: _vermelho,
                  minimumSize: const Size(42, 42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.mic, size: 20),
              ),
              const SizedBox(width: 6),
              FilledButton(
                onPressed: _enviarItem,
                style: FilledButton.styleFrom(
                  backgroundColor: _vermelho,
                  foregroundColor: _branco,
                  minimumSize: const Size(42, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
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
                  label: Text(
                    _histItens[i],
                    style: const TextStyle(fontSize: 11, color: _cinzaTexto),
                  ),
                  backgroundColor: _cinzaClaro,
                  side: const BorderSide(color: _cinzaBorda),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onPressed: () => _definirTexto(_ctrlItem, _histItens[i]),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _campoCategoriaAutocomplete()),
              const SizedBox(width: 6),
              SizedBox(
                width: 96,
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: tipoAtual,
                  decoration: _decoracao('Tipo'),
                  items: widget.tiposQuantidade
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(
                            t,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      )
                      .toList(),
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
              _botaoAcaoTodos(
                rotulo: 'Ocultar todos',
                icone: Icons.unfold_less,
                cor: _cinzaTexto,
                onPressed: () => _setTodas(false),
              ),
              const SizedBox(width: 8),
              _botaoAcaoTodos(
                rotulo: 'Expandir todos',
                icone: Icons.unfold_more,
                cor: _vermelho,
                onPressed: () => _setTodas(true),
              ),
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
      onWillAccept: (item) =>
          item != null && _normalizarCat(item.categoria) != cat,
      onAccept: (item) {
        setState(() => _expandidas[cat] = true);
        widget.aoMoverItemCategoria(item, cat);
      },
      builder: (_, candidateData, __) => Container(
        color: candidateData.isNotEmpty
            ? _vermelho.withOpacity(0.06)
            : Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  ReorderableDragStartListener(
                    index: index,
                    child: const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Icon(
                        Icons.drag_indicator,
                        size: 18,
                        color: _cinzaTexto,
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: alternar,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          '$cat (${listaCat.length})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 22,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _editarCat(cat),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    tooltip: 'Editar categoria',
                    icon: const Icon(Icons.edit, size: 17, color: _cinzaTexto),
                  ),
                  IconButton(
                    onPressed: alternar,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    icon: Icon(
                      expandida ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                      color: expandida ? _vermelho : _cinzaTexto,
                    ),
                  ),
                ],
              ),
            ),
            if (expandida)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Column(
                  children: listaCat.map((item) {
                    final card = CardItemLista(
                      item: item,
                      corFundo: _cinzaClaro,
                      corTextoSecundario: _cinzaTexto,
                      corDestaque: _vermelho,
                      aoDiminuir: () => widget.aoAlterarQuantidade(item, -1),
                      aoAumentar: () => widget.aoAlterarQuantidade(item, 1),
                      aoEditar: () => _editarItem(item),
                      aoRemover: () => widget.aoRemoverItem(item),
                    );
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: LongPressDraggable<Itens>(
                        data: item,
                        feedback: Material(
                          elevation: 4,
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(width: 280, child: card),
                        ),
                        childWhenDragging: Opacity(opacity: 0.4, child: card),
                        child: card,
                      ),
                    );
                  }).toList(),
                ),
              ),
            const Divider(height: 1, color: _cinzaBorda),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, List<Itens>> agrupados = {};
    for (final item in widget.itens) {
      final cat = _normalizarCat(item.categoria);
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
        const Divider(height: 1, color: _cinzaBorda),
        Expanded(
          child: _ordemCats.isEmpty
              ? const Center(
                  child: Text(
                    'Nenhum item na lista.\nAdicione pelo campo itens.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _cinzaTexto),
                  ),
                )
              : ReorderableListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  buildDefaultDragHandles: false,
                  itemCount: _ordemCats.length,
                  onReorder: (oldIndex, newIndex) {
                    setState(() {
                      if (newIndex > oldIndex) newIndex -= 1;
                      final movida = _ordemCats.removeAt(oldIndex);
                      _ordemCats.insert(newIndex, movida);
                    });
                  },
                  itemBuilder: (_, index) {
                    final cat = _ordemCa
