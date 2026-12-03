import 'package:flutter/material.dart';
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
  });

  @override
  State<MenuListas> createState() => _MenuListasState();
}

class _MenuListasState extends State<MenuListas> {
  final TextEditingController _controladorItens = TextEditingController();
  final TextEditingController _controladorCategoria = TextEditingController();
  final FocusNode _focoCampoItens = FocusNode();
  final Map<String, bool> _categoriasExpandidas = {};

  @override
  void dispose() {
    _controladorItens.dispose();
    _controladorCategoria.dispose();
    _focoCampoItens.dispose();
    super.dispose();
  }

  void _enviarItem() {
    final nome = _controladorItens.text.trim();
    if (nome.isEmpty) return;

    final categoriaBruta = _controladorCategoria.text.trim();
    final categoria = categoriaBruta.isEmpty ? 'Geral' : categoriaBruta;
    final tipo = widget.tiposQuantidade.contains(widget.tipoSelecionado)
        ? widget.tipoSelecionado
        : widget.tiposQuantidade.first;

    _categoriasExpandidas.putIfAbsent(categoria, () => true);
    widget.aoAdicionarItem(
      nome: nome,
      categoria: categoria,
      tipoQuantidade: tipo,
    );
    _controladorItens.clear();
  }

  void _focarMicrofone() {
    FocusScope.of(context).requestFocus(_focoCampoItens);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Foque no campo Itens e use o microfone do teclado para ditar o item.',
        ),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _abrirDialogoEditarCategoria(String categoriaAtual) async {
    final controlador = TextEditingController(text: categoriaAtual);
    final novoNome = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar categoria'),
        content: TextField(
          controller: controlador,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (val) => Navigator.of(context).pop(val.trim()),
          decoration: const InputDecoration(
            labelText: 'Nome da categoria',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controlador.text.trim()),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    controlador.dispose();

    if (novoNome != null && novoNome.isNotEmpty && novoNome != categoriaAtual) {
      final expandidaAnterior = _categoriasExpandidas.remove(categoriaAtual) ?? true;
      setState(() {
        _categoriasExpandidas[novoNome] = expandidaAnterior;
      });
      widget.aoRenomearCategoria(categoriaAtual, novoNome);
    }
  }

  String _formatarQuantidade(double qtd) {
    if (qtd == qtd.roundToDouble()) {
      return qtd.toInt().toString();
    }
    return qtd.toStringAsFixed(1).replaceAll('.', ',');
  }

  Widget _construirCardItem(
    Itens item,
    Color branco,
    Color cinzaClaro,
    Color cinzaBorda,
    Color cinzaTexto,
    Color vermelho,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cinzaClaro,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            Icons.drag_indicator,
            size: 18,
            color: cinzaTexto,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              item.nome,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            onPressed: () => widget.aoAlterarQuantidade(item, -1),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.remove_circle_outline),
            color: cinzaTexto,
          ),
          Text(
            '${_formatarQuantidade(item.quantidade)} ${item.tipoQuantidade}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: vermelho,
            ),
          ),
          IconButton(
            onPressed: () => widget.aoAlterarQuantidade(item, 1),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add_circle_outline),
            color: vermelho,
          ),
          IconButton(
            onPressed: () => widget.aoRemoverItem(item),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.delete_outline),
            color: cinzaTexto,
          ),
        ],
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
      agrupados.putIfAbsent(item.categoria, () => []).add(item);
      _categoriasExpandidas.putIfAbsent(item.categoria, () => true);
    }
    final categorias = agrupados.keys.toList();

    return Column(
      children: [
        Container(
          color: branco,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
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
                      decoration: InputDecoration(
                        labelText: 'Itens',
                        hintText: 'Digite ou dite um item...',
                        filled: true,
                        fillColor: cinzaClaro,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: cinzaBorda),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: cinzaBorda),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: vermelho, width: 1.5),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    onPressed: _focarMicrofone,
                    tooltip: 'Adicionar por microfone',
                    style: IconButton.styleFrom(
                      side: const BorderSide(color: cinzaBorda),
                      backgroundColor: cinzaClaro,
                      foregroundColor: vermelho,
                      minimumSize: const Size(48, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.mic),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _enviarItem,
                    style: FilledButton.styleFrom(
                      backgroundColor: vermelho,
                      foregroundColor: branco,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _controladorCategoria,
                      decoration: InputDecoration(
                        labelText: 'Categoria',
                        hintText: 'Geral',
                        isDense: true,
                        filled: true,
                        fillColor: cinzaClaro,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: cinzaBorda),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: cinzaBorda),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: vermelho, width: 1.5),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      value: widget.tiposQuantidade.contains(widget.tipoSelecionado)
                          ? widget.tipoSelecionado
                          : widget.tiposQuantidade.first,
                      decoration: InputDecoration(
                        labelText: 'Tipo',
                        isDense: true,
                        filled: true,
                        fillColor: cinzaClaro,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: cinzaBorda),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: cinzaBorda),
                        ),
                      ),
                      items: widget.tiposQuantidade
                          .map(
                            (tipo) => DropdownMenuItem(
                              value: tipo,
                              child: Text(
                                tipo,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (valor) {
                        if (valor != null) widget.aoMudarTipo(valor);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: cinzaBorda),
        Expanded(
          child: categorias.isEmpty
              ? const Center(
                  child: Text(
                    'Nenhum item na lista.\nAdicione pelo campo Itens.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: cinzaTexto),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: categorias.length,
                  itemBuilder: (context, index) {
                    final categoria = categorias[index];
                    final listaCat = agrupados[categoria]!;
                    final expandida = _categoriasExpandidas[categoria] ?? true;

                    return DragTarget<Itens>(
                      onWillAccept: (item) =>
                          item != null && item.categoria != categoria,
                      onAccept: (item) {
                        setState(() => _categoriasExpandidas[categoria] = true);
                        widget.aoMoverItemCategoria(item, categoria);
                      },
                      builder: (context, candidateData, rejectedData) {
                        final emHover = candidateData.isNotEmpty;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: emHover ? vermelho.withOpacity(0.06) : branco,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: emHover ? vermelho : cinzaBorda,
                              width: emHover ? 1.5 : 1,
                            ),
                          ),
                          child: Theme(
                            data: Theme.of(context).copyWith(
                              dividerColor: Colors.transparent,
                            ),
                            child: ExpansionTile(
                              key: PageStorageKey('cat_$categoria'),
                              initiallyExpanded: expandida,
                              onExpansionChanged: (aberta) {
                                setState(
                                  () => _categoriasExpandidas[categoria] = aberta,
                                );
                              },
                              iconColor: vermelho,
                              collapsedIconColor: cinzaTexto,
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '$categoria (${listaCat.length})',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () =>
                                        _abrirDialogoEditarCategoria(categoria),
                                    visualDensity: VisualDensity.compact,
                                    tooltip: 'Editar categoria',
                                    icon: const Icon(Icons.edit, size: 18),
                                    color: cinzaTexto,
                                  ),
                                ],
                              ),
                              children: listaCat.map((item) {
                                return Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(12, 0, 8, 10),
                                  child: LongPressDraggable<Itens>(
                                    data: item,
                                    feedback: Material(
                                      elevation: 4,
                                      borderRadius: BorderRadius.circular(8),
                                      child: SizedBox(
                                        width: 280,
                                        child: _construirCardItem(
                                          item,
                                          branco,
                                          cinzaClaro,
                                          cinzaBorda,
                                          cinzaTexto,
                                          vermelho,
                                        ),
                                      ),
                                    ),
                                    childWhenDragging: Opacity(
                                      opacity: 0.4,
                                      child: _construirCardItem(
                                        item,
                                        branco,
                                        cinzaClaro,
                                        cinzaBorda,
                                        cinzaTexto,
                                        vermelho,
                                      ),
                                    ),
                                    child: _construirCardItem(
                                      item,
                                      branco,
                                      cinzaClaro,
                                      cinzaBorda,
                                      cinzaTexto,
                                      vermelho,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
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
