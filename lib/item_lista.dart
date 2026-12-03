import 'package:flutter/material.dart';
import 'itens.dart';

class CardItemLista extends StatefulWidget {
  final Itens item;
  final Color corFundo;
  final Color corTextoSecundario;
  final Color corDestaque;
  final VoidCallback aoDiminuir;
  final VoidCallback aoAumentar;
  final VoidCallback aoEditar;
  final VoidCallback aoRemover;

  const CardItemLista({
    super.key,
    required this.item,
    required this.corFundo,
    required this.corTextoSecundario,
    required this.corDestaque,
    required this.aoDiminuir,
    required this.aoAumentar,
    required this.aoEditar,
    required this.aoRemover,
  });

  @override
  State<CardItemLista> createState() => _CardItemListaState();
}

class _CardItemListaState extends State<CardItemLista> {
  bool _marcado = false;

  String _formatarQtd(double qtd) {
    return qtd == qtd.roundToDouble()
        ? qtd.toInt().toString()
        : qtd.toStringAsFixed(1).replaceAll('.', ',');
  }

  @override
  Widget build(BuildContext context) {
    final corNormal = Theme.of(context).brightness == Brightness.dark
        ? Colors.white
        : Colors.black;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: widget.corFundo,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            Icons.drag_indicator,
            size: 18,
            color: widget.corTextoSecundario,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _marcado = !_marcado),
              child: Text(
                widget.item.nome,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _marcado ? widget.corTextoSecundario : corNormal,
                  decoration: _marcado
                      ? TextDecoration.underline
                      : TextDecoration.none,
                  decorationColor: widget.corTextoSecundario,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 112,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 30,
                  height: 30,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: widget.aoDiminuir,
                    icon: const Icon(Icons.remove_circle_outline, size: 19),
                    color: widget.corTextoSecundario,
                  ),
                ),
                Expanded(
                  child: Text(
                    '${_formatarQtd(widget.item.quantidade)} ${widget.item.tipoQuantidade}',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: widget.corDestaque,
                    ),
                  ),
                ),
                SizedBox(
                  width: 30,
                  height: 30,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: widget.aoAumentar,
                    icon: const Icon(Icons.add_circle_outline, size: 19),
                    color: widget.corDestaque,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 30,
            height: 30,
            child: IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: widget.aoEditar,
              tooltip: 'Editar item',
              icon: const Icon(Icons.edit, size: 18),
              color: widget.corTextoSecundario,
            ),
          ),
          SizedBox(
            width: 30,
            height: 30,
            child: IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: widget.aoRemover,
              icon: const Icon(Icons.delete_outline, size: 18),
              color: widget.corTextoSecundario,
            ),
          ),
        ],
      ),
    );
  }
}
