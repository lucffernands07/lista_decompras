import 'package:flutter/material.dart';
import 'Itens.dart';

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

  const MenuListas({
    super.key,
    required this.itens,
    required this.tiposQuantidade,
    required this.tipoSelecionado,
    required this.aoMudarTipo,
    required this.aoAdicionarItem,
    required this.aoAlterarQuantidade,
    required this.aoRemoverItem,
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

  String _formatarQuantidade(double qtd) {
    if (qtd == qtd.roundToDouble()) {
      return qtd.toInt().toString();
    }
    return qtd.toStringAsFixed(1).replaceAll('.', ',');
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
                        
