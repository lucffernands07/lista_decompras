import 'package:flutter/material.dart';
import 'itens.dart';

class CardItemLista extends StatelessWidget {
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

  String _formatarQtd(double qtd) {
    return qtd == qtd.roundToDouble()
        ? qtd.toInt().toString()
        : qtd.toStringAsFixed(1).replaceAll('.', ',');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: corFundo,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.drag_indicator, size: 18, color: corTextoSecundario),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              item.nome,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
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
                    onPressed: aoDiminuir,
                    icon: const Icon(Icons.remove_circle_outline, size: 19),
                    color: corTextoSecundario,
                  ),
                ),
                Expanded(
                  child: Text(
                    '${_formatarQtd(item.quantidade)} ${item.tipoQuantidade}',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: corDestaque,
                    ),
                  ),
                ),
                SizedBox(
                  width: 30,
                  height: 30,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: aoAumentar,
                    icon: const Icon(Icons.add_circle_outline, size: 19),
                    color: corDestaque,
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
              onPressed: aoEditar,
              tooltip: 'Editar item',
              icon: const Icon(Icons.edit, size: 18),
              color: corTextoSecundario,
            ),
          ),
          SizedBox(
            width: 30,
            height: 30,
            child: IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: aoRemover,
              icon: const Icon(Icons.delete_outline, size: 18),
              color: corTextoSecundario,
            ),
          ),
        ],
      ),
    );
  }
}
