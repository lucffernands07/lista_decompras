import 'dart:js_interop';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import 'dialogo_edit.dart';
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
  bool _ouvindoMicrofone = false;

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

  void _acionarMicrofone() {
    FocusScope.of(context).requestFocus(_focoCampoItens);
    if (!kIsWeb) return;

    try {
      final win = web.window as JSObject;
      final ctor =
          win.getProperty('SpeechRecognition'.toJS) ??
          win.getProperty('webkitSpeechRecognition'.toJS);
      if (ctor == null || ctor.isUndefinedOrNull) return;

      final rec = (ctor as JSFunction).callAsConstructor<JSObject>();
      rec.setProperty('lang'.toJS, 'pt-BR'.toJS);
      rec.setProperty('interimResults'.toJS, false.toJS);
      rec.setProperty('maxAlternatives'.toJS, 1.toJS);

      rec.setProperty(
        'onstart'.toJS,
        ((JSAny? _) {
          if (mounted) setState(() => _ouvindoMicrofone = true);
        }).toJS,
      );
      rec.setProperty(
        'onresult'.toJS,
        ((JSAny? event) {
          final ev = event as JSObject?;
          final results = ev?.getProperty('results'.toJS) as JSObject?;
          final alt = (results?.getProperty(0.toJS) as JSObject?)
              ?.getProperty(0.toJS) as JSObject?;
          final texto = alt?.getProperty('transcript'.toJS)?.toString().trim() ?? '';
          if (texto.isNotEmpty && mounted) {
            setState(() {
              _controladorItens.text = texto;
              _controladorItens.selection = TextSelection.fromPosition(
                TextPosition(offset: texto.length),
              );
            });
          }
        }).toJS,
      );
      rec.setProperty(
        'onerror'.toJS,
        ((JSAny? _) {
          if (mounted) setState(() => _ouvindoMicrofone = false);
        }).toJS,
      );
      rec.setProperty(
        'onend'.toJS,
        ((JSAny? _) {
          if (mounted) setState(() => _ouvindoMicrofone = false);
        }).toJS,
      );
      rec.callMethod('start'.toJS);
    } catch (_) {
      if (mounted) setState(() => _ouvindoMicrofone = false);
    }
  }

  Future<void> _editarCategoria(String atual) async {
    final novo = await mostrarDialogoEditarCategoria(context, atual);
    if (novo == null) return;
    final expandida = _categoriasExpandidas.remove(atual) ?? true;
    setState(() => _categoriasExpandidas[novo] = expandida);
    widget.aoRenomearCategoria(atual, novo);
  }

  Future<void> _editarItem(Itens item) async {
    final res = await mostrarDialogoEditarItem(
      context,
      item,
      widget.tiposQuantidade,
    );
    if (res != null) {
      widget.aoEditarItem(item, res.$1, res.$2);
    }
  }

  String _formatarQtd(double qtd) {
    return qtd == qtd.roundToDouble()
        ? qtd.toInt().toString()
        : qtd.toStringAsFixed(1).replaceAll('.', ',');
  }

  Widget _cardItem(Itens item, Color cinzaClaro, Color cinzaTexto, Color vermelho) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cinzaClaro,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.drag_indicator, size: 18, color: cinzaTexto),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              item.nome,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            onPressed: () => widget.aoAlterarQuantidade(item, -1),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.remove_circle_outline),
            color: cinzaTexto,
          ),
          Text(
            '${_formatarQtd(item.quantidade)} ${item.tipoQuantidade}',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: vermelho),
          ),
          IconButton(
            onPressed: () => widget.aoAlterarQuantidade(item, 1),
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add_circle_outline),
            color: vermelho,
          ),
          IconButton(
            onPressed: () => _editarItem(item),
            visualDensity: VisualDensity.compact,
            tooltip: 'Editar item',
            icon: const Icon(Icons.edit, size: 18),
            color: cinzaTexto,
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
        horizontal: dense ? 12 : 14,
        vertical: dense ? 10 : 12,
      ),
      border: bordaNormal,
      enabledBorder: bordaNormal,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: vermelho, width: 1.5),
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
                      decoration: _decoracao(
                        'Itens',
                        cinzaClaro,
                        cinzaBorda,
                        vermelho,
                        hint: 'Digite ou dite um item...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    onPressed: _acionarMicrofone,
                    tooltip: 'Adicionar por microfone',
                    style: IconButton.styleFrom(
                      side: BorderSide(
                        color: _ouvindoMicrofone ? vermelho : cinzaBorda,
                      ),
                      backgroundColor:
                          _ouvindoMicrofone ? vermelho.withOpacity(0.1) : cinzaClaro,
                      foregroundColor: vermelho,
                      minimumSize: const Size(48, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: Icon(_ouvindoMicrofone ? Icons.graphic_eq : Icons.mic),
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
                      decoration: _decoracao(
                        'Categoria',
                        cinzaClaro,
                        cinzaBorda,
                        vermelho,
                        hint: 'Geral',
                        dense: true,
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
                    final cat = categorias[index];
                    final listaCat = agrupados[cat]!;
                    final expandida = _categoriasExpandidas[cat] ?? true;

                    return DragTarget<Itens>(
                      onWillAccept: (item) => item != null && item.categoria != cat,
                      onAccept: (item) {
                        setState(() => _categoriasExpandidas[cat] = true);
                        widget.aoMoverItemCategoria(item, cat);
                      },
                      builder: (context, candidateData, _) {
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
                              key: PageStorageKey('cat_$cat'),
                              initiallyExpanded: expandida,
                              onExpansionChanged: (aberta) {
                                setState(() => _categoriasExpandidas[cat] = aberta);
                              },
                              iconColor: vermelho,
                              collapsedIconColor: cinzaTexto,
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '$cat (${listaCat.length})',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _editarCategoria(cat),
                                    visualDensity: VisualDensity.compact,
                                    tooltip: 'Editar categoria',
                                    icon: const Icon(Icons.edit, size: 18),
                                    color: cinzaTexto,
                                  ),
                                ],
                              ),
                              children: listaCat.map((item) {
                                final card = _cardItem(
                                  item,
                                  cinzaClaro,
                                  cinzaTexto,
                                  vermelho,
                                );
                                return Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(12, 0, 8, 10),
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
