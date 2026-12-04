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
  final TextEditingController _controladorItens = TextEditingController();
  final TextEditingController _controladorCategoria = TextEditingController();
  final FocusNode _focoCampoItens = FocusNode();
  final Map<String, bool> _categoriasExpandidas = {};
  final List<String> _ordemCategorias = [];
  final List<String> _historicoItens = [];
  final List<String> _historicoCategorias = ['GERAL', 'MERCEARIA', 'MISTURA'];

  @override
  void dispose() {
    _controladorItens.dispose();
    _controladorCategoria.dispose();
    _focoCampoItens.dispose();
    super.dispose();
  }

  String _formatarNomeItem(String bruto) {
    final limpo = bruto.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (limpo.isEmpty) return '';
    final palavras = limpo.split(' ');
    if (palavras.length > 1) {
      return palavras
          .map((p) => p.isEmpty ? p : '${p[0].toUpperCase()}${p.substring(1)}')
          .join(' ');
    }
    return limpo.toLowerCase();
  }

  void _registrarHistorico(List<String> lista, String valor) {
    final limpo = valor.trim();
    if (limpo.isEmpty) return;
    lista.removeWhere((e) => e.toLowerCase() == limpo.toLowerCase());
    lista.insert(0, limpo);
    if (lista.length > 12) {
      lista.removeRange(12, lista.length);
    }
  }

  void _sincronizarOrdemCategorias(Iterable<String> atuais) {
    _ordemCategorias.removeWhere((cat) => !atuais.contains(cat));
    for (final cat in atuais) {
      if (!_ordemCategorias.contains(cat)) {
        _ordemCategorias.add(cat);
      }
    }
  }

  void _enviarItem() {
    final nome = _formatarNomeItem(_controladorItens.text);
    if (nome.isEmpty) return;

    final categoriaBruta = _controladorCategoria.text.trim().toUpperCase();
    final categoria = categoriaBruta.isEmpty ? 'GERAL' : categoriaBruta;
    final tipo = widget.tiposQuantidade.contains(widget.tipoSelecionado)
        ? widget.tipoSelecionado
        : widget.tiposQuantidade.first;

    setState(() {
      _registrarHistorico(_historicoItens, nome);
      _registrarHistorico(_historicoCategorias, categoria);
      _categoriasExpandidas[categoria] = true;
      if (!_ordemCategorias.contains(categoria)) {
        _ordemCategorias.add(categoria);
      }
    });

    widget.aoAdicionarItem(
      nome: nome,
      categoria: categoria,
      tipoQuantidade: tipo,
    );
    _controladorItens.clear();
  }

  void _acionarMicrofone() {
    FocusScope.of(context).requestFocus(_focoCampoItens);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Campo itens focado — use o microfone do teclado para ditar.',
        ),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _editarCategoria(String atual) async {
    final novoBruto = await mostrarDialogoEditarCategoria(context, atual);
    if (novoBruto == null) return;
    final novo = novoBruto.trim().toUpperCase();
    if (novo.isEmpty || novo == atual) return;

    final expandida = _categoriasExpandidas.remove(atual) ?? true;
    final idx = _ordemCategorias.indexOf(atual);
    setState(() {
      _categoriasExpandidas[novo] = expandida;
      _registrarHistorico(_historicoCategorias, novo);
      if (idx != -1) {
        _ordemCategorias[idx] = novo;
      }
    });
    widget.aoRenomearCategoria(atual, novo);
  }

  Future<void> _editarItem(Itens item) async {
    final res = await mostrarDialogoEditarItem(
      context,
      item,
      widget.tiposQuantidade,
    );
    if (res != null) {
      final nomeFormatado = _formatarNomeItem(res.$1);
      if (nomeFormatado.isEmpty) return;
      widget.aoEditarItem(item, nomeFormatado, res.$2);
    }
  }

  InputDecoration _decoracao(
    String label,
    Color cinzaClaro,
    Color cinzaBorda,
    Color vermelho, {
    String? hint,
    bool dense = false,
  }) {
    final bordaNormal = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: cinzaBorda),
    );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      isDense: dense,
      filled: true,
      fillColor: cinzaClaro,
      contentPadding: EdgeInsets.symmetric(
        horizontal: dense ? 10 : 12,
        vertical: dense ? 8 : 10,
      ),
      border: bordaNormal,
      enabledBorder: bordaNormal,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: vermelho, width: 1.5),
      ),
    );
  }

  Widget _barraHistorico(
    List<String> opcoes,
    ValueChanged<String> aoSelecionar,
    Color cinzaClaro,
    Color cinzaBorda,
    Color cinzaTexto,
  ) {
    if (opcoes.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 30,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: opcoes.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final texto = opcoes[i];
          return ActionChip(
            label: Text(
              texto,
              style: TextStyle(fontSize: 11, color: cinzaTexto),
            ),
            backgroundColor: cinzaClaro,
            side: BorderSide(color: cinzaBorda),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onPressed: () => aoSelecionar(texto),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const branco = Color(0xFFFFFFFF);
    const cinzaClaro = Color(0xFFF4F4F5);
    const cinzaBorda = Color(0xFFD4D4D8);
    const cinzaTexto = Color(0xFF52525B);
    const vermelho = Color(0xFFDC2626);

    final Map<String, List<Itens>> agrupados = {};
    for (final item in widget.itens) {
      final catNormalizada = item.categoria.trim().toUpperCase().isEmpty
          ? 'GERAL'
          : item.categoria.trim().toUpperCase();
      agrupados.putIfAbsent(catNormalizada, () => []).add(item);
      _categoriasExpandidas.putIfAbsent(catNormalizada, () => true);
    }
    _sincronizarOrdemCategorias(agrupados.keys);
    final categorias = List<String>.from(_ordemCategorias);

    return Column(
      children: [
        Container(
          color: branco,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controladorItens,
                      focusNode: _focoCampoItens,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _enviarItem(),
                      decoration: _decoracao(
                        'Itens',
                        cinzaClaro,
                        cinzaBorda,
                        vermelho,
                        hint: 'Digite ou dite um item...',
                        dense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.outlined(
                    onPressed: _acionarMicrofone,
                    tooltip: 'Adicionar por microfone',
                    style: IconButton.styleFrom(
                      side: const BorderSide(color: cinzaBorda),
                      backgroundColor: cinzaClaro,
                      foregroundColor: vermelho,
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
                      backgroundColor: vermelho,
                      foregroundColor: branco,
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
              if (_historicoItens.isNotEmpty) ...[
                const SizedBox(height: 6),
                _barraHistorico(
                  _historicoItens,
                  (val) {
                    setState(() {
                      _controladorItens.text = val;
                      _controladorItens.selection = TextSelection.fromPosition(
                        TextPosition(offset: val.length),
                      );
                    });
                  },
                  cinzaClaro,
                  cinzaBorda,
                  cinzaTexto,
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controladorCategoria,
                      textCapitalization: TextCapitalization.characters,
                      decoration: _decoracao(
                        'Categoria',
                        cinzaClaro,
                        cinzaBorda,
                        vermelho,
                        hint: 'GERAL',
                        dense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 96,
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: widget.tiposQuantidade.contains(widget.tipoSelecionado)
                          ? widget.tipoSelecionado
                          : widget.tiposQuantidade.first,
                      decoration: _decoracao(
                        'Tipo',
                        cinzaClaro,
                        cinzaBorda,
                        vermelho,
                        dense: true,
                      ),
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
              const SizedBox(height: 6),
              _barraHistorico(
                _historicoCategorias,
                (val) {
                  final maiusculo = val.toUpperCase();
                  setState(() {
                    _controladorCategoria.text = maiusculo;
                    _controladorCategoria.selection = TextSelection.fromPosition(
                      TextPosition(offset: maiusculo.length),
                    );
                  });
                },
                cinzaClaro,
                cinzaBorda,
                cinzaTexto,
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: cinzaBorda),
        Expanded(
          child: categorias.isEmpty
              ? const Center(
                  child: Text(
                    'Nenhum item na lista.\nAdicione pelo campo itens.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: cinzaTexto),
                  ),
                )
              : ReorderableListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  buildDefaultDragHandles: false,
                  itemCount: categorias.length,
                  onReorder: (oldIndex, newIndex) {
                    setState(() {
                      if (newIndex > oldIndex) newIndex -= 1;
                      final movida = _ordemCategorias.removeAt(oldIndex);
                      _ordemCategorias.insert(newIndex, movida);
                    });
                  },
                  itemBuilder: (context, index) {
                    final cat = categorias[index];
                    final listaCat = agrupados[cat]!;
                    final expandida = _categoriasExpandidas[cat] ?? true;

                    return DragTarget<Itens>(
                      key: ValueKey('drag_cat_$cat'),
                      onWillAccept: (item) =>
                          item != null &&
                          item.categoria.trim().toUpperCase() != cat,
                      onAccept: (item) {
                        setState(() => _categoriasExpandidas[cat] = true);
                        widget.aoMoverItemCategoria(item, cat);
                      },
                      builder: (context, candidateData, _) {
                        final emHover = candidateData.isNotEmpty;
                        return Container(
                          color: emHover ? vermelho.withOpacity(0.06) : Colors.transparent,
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
                                          color: cinzaTexto,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: InkWell(
                                        onTap: () => setState(
                                          () => _categoriasExpandidas[cat] = !expandida,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 2),
                                          child: Text(
                                            '$cat (${listaCat.length})',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 15,
                                              letterSpacing: 0.3,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => _editarCategoria(cat),
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 32,
                                        minHeight: 32,
                                      ),
                                      tooltip: 'Editar categoria',
                                      icon: const Icon(Icons.edit, size: 17),
                                      color: cinzaTexto,
                                    ),
                                    IconButton(
                                      onPressed: () => setState(
                                        () => _categoriasExpandidas[cat] = !expandida,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 32,
                                        minHeight: 32,
                                      ),
                                      icon: Icon(
                                        expandida
                                            ? Icons.expand_less
                                            : Icons.expand_more,
                                        size: 20,
                                        color: expandida ? vermelho : cinzaTexto,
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
                                        corFundo: cinzaClaro,
                                        corTextoSecundario: cinzaTexto,
                                        corDestaque: vermelho,
                                        aoDiminuir: () =>
                                            widget.aoAlterarQuantidade(item, -1),
                                        aoAumentar: () =>
                                            widget.aoAlterarQuantidade(item, 1),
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
                                          childWhenDragging: Opacity(
                                            opacity: 0.4,
                                            child: card,
                                          ),
                                          child: card,
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              const Divider(height: 1, color: cinzaBorda),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
