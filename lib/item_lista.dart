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
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final corNormal = escuro ? Colors.white : Colors.black;
    final corCinzaClaro = escuro ? Colors.grey.shade400 : Colors.grey.shade300;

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
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => setState(() => _marcado = !_marcado),
                  child: Text(
                    widget.item.nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: _marcado ? corCinzaClaro : corNormal,
                      decoration: _marcado
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      decorationColor: corCinzaClaro,
                      decorationThickness: 1.6,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: widget.aoDiminuir,
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          Icons.remove_circle_outline,
                          size: 18,
                          color: widget.corTextoSecundario,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${_formatarQtd(widget.item.quantidade)} ${widget.item.tipoQuantidade}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: widget.corDestaque,
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: widget.aoAumentar,
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          Icons.add_circle_outline,
                          size: 18,
                          color: widget.corDestaque,
                        ),
                      ),
                    ),
                  ],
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
