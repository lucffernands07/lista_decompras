// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:js' as js;
import 'package:flutter/foundation.dart';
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

    if (!kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Foque no campo Itens e use o microfone do teclado para ditar o item.',
          ),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    try {
      final windowObj = js.context['window'];
      final speechCtor = windowObj['SpeechRecognition'] ??
          windowObj['webkitSpeechRecognition'];

      if (speechCtor == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Reconhecimento de voz não disponível neste navegador; use o microfone do teclado.',
            ),
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

      final recognition = js.JsObject(speechCtor as js.JsFunction);
      recognition['lang'] = 'pt-BR';
      recognition['interimResults'] = false;
      recognition['maxAlternatives'] = 1;

      recognition['onstart'] = js.allowInterop((_) {
        if (mounted) {
          setState(() => _ouvindoMicrofone = true);
        }
      });

      recognition['onresult'] = js.allowInterop((event) {
        try {
          final results = event['results'];
          final transcript = results[0][0]['transcript']?.toString() ?? '';
          if (transcript.trim().isNotEmpty && mounted) {
            setState(() {
              _controladorItens.text = transcript.trim();
              _controladorItens.selection = TextSelection.fromPosition(
                TextPosition(offset: _controladorItens.text.length),
              );
            });
          }
        } catch (_) {}
      });

      recognition['onerror'] = js.allowInterop((_) {
        if (mounted) {
          setState(() => _ouvindoMicrofone = false);
        }
      });

      recognition['onend'] = js.allowInterop((_) {
        if (mounted) {
          setState(() => _ouvindoMicrofone = false);
        }
      });

      recognition.callMethod('start');
    } catch (_) {
      if (mounted) {
        setState(() => _ouvindoMicrofone = false);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível iniciar o microfone; use o microfone do teclado.',
          ),
          duration: Duration(seconds: 2),
        ),
      );
    }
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

  Future<void> _abrirDialogoEditarItem(Itens item) async {
    final controladorNome = TextEditingController(text: item.nome);
    final opcoesTipo = widget.tiposQuantidade.contains(item.tipoQuantidade)
        ? widget.tiposQuantidade
        : [item.tipoQuantidade, ...widget.tiposQuantidade];
    String tipoEscolhido = item.tipoQuantidade;

    final resultado = await showDialog<(String, String)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Editar item'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controladorNome,
                autofocus: true,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Nome do item',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: tipoEscolhido,
                decoration: const InputDecoration(
                  labelText: 'Tipo de quantidade',
                ),
                items: opcoesTipo
                    .map(
                      (tipo) => DropdownMenuItem(
                        value: tipo,
                        child: Text(tipo),
                      ),
                    )
                    .toList(),
                onChanged: (valor) {
                  if (valor != null) {
                    setDialogState(() => tipoEscolhido = valor);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final nomeLimpo = controladorNome.text.trim();
                if (nomeLimpo.isEmpty) return;
                Navigator.of(context).pop((nomeLimpo, tipoEscolhido));
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
    controladorNome.dispose();

    if (resultado != null) {
      widget.aoEditarItem(item, resultado.$1, resultado.$2);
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
            '${_formatarQuantidade(item.quantidade)}${item.tipoQuantidade}',
            style: TextStyle(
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
            onPressed: () => _abrirDialogoEditarItem(item),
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
                          borderSide: BorderSide(color: vermelho, width: 1.5),
                        ),
                      ),
                    ),

                    
