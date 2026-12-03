import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const ListaDeComprasApp());
}

class ListaDeComprasApp extends StatelessWidget {
  const ListaDeComprasApp({super.key});

  @override
  Widget build(BuildContext context) {
    const branco = Color(0xFFFFFFFF);
    const cinzaClaro = Color(0xFFF4F4F5);
    const cinzaBorda = Color(0xFFD4D4D8);
    const cinzaTexto = Color(0xFF52525B);
    const vermelho = Color(0xFFDC2626);

    return MaterialApp(
      title: 'Lista de Compras',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: branco,
        colorScheme: const ColorScheme.light(
          primary: vermelho,
          onPrimary: branco,
          surface: branco,
          onSurface: Color(0xFF18181B),
          surfaceContainerHighest: cinzaClaro,
          outlineVariant: cinzaBorda,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: branco,
          foregroundColor: Color(0xFF18181B),
          elevation: 0,
          scrolledUnderElevation: 0,
          shape: Border(bottom: BorderSide(color: cinzaBorda)),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: branco,
          indicatorColor: vermelho.withOpacity(0.12),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected ? vermelho : cinzaTexto,
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return IconThemeData(
              color: selected ? vermelho : cinzaTexto,
            );
          }),
        ),
      ),
      home: const TelaPrincipal(),
    );
  }
}

class ItemProduto {
  final String id;
  final String nome;
  final String categoria;
  final String tipoQuantidade;
  final double quantidade;

  const ItemProduto({
    required this.id,
    required this.nome,
    required this.categoria,
    required this.tipoQuantidade,
    required this.quantidade,
  });

  ItemProduto copyWith({
    String? nome,
    String? categoria,
    String? tipoQuantidade,
    double? quantidade,
  }) {
    return ItemProduto(
      id: id,
      nome: nome ?? this.nome,
      categoria: categoria ?? this.categoria,
      tipoQuantidade: tipoQuantidade ?? this.tipoQuantidade,
      quantidade: quantidade ?? this.quantidade,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'nome': nome,
        'categoria': categoria,
        'tipoQuantidade': tipoQuantidade,
        'quantidade': quantidade,
      };

  factory ItemProduto.fromMap(Map<String, dynamic> map) => ItemProduto(
        id: map['id']?.toString() ?? '',
        nome: map['nome']?.toString() ?? '',
        categoria: map['categoria']?.toString() ?? 'Geral',
        tipoQuantidade: map['tipoQuantidade']?.toString() ?? 'UN',
        quantidade: (map['quantidade'] as num?)?.toDouble() ?? 1,
      );
}

class TelaPrincipal extends StatefulWidget {
  const TelaPrincipal({super.key});

  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  static const _chaveLista = 'lista_decompras_itens_v2';
  static const _chaveTiposQtd = 'lista_decompras_tipos_qtd_v1';
  static const List<String> _tiposPadrao = ['UN', 'KG', 'L', 'GR', 'PCT', 'CX'];

  int _indiceAtual = 0;
  final TextEditingController _controladorItens = TextEditingController();
  final TextEditingController _controladorCategoria = TextEditingController();
  final TextEditingController _controladorNovoTipo = TextEditingController();
  final FocusNode _focoCampoItens = FocusNode();

  List<ItemProduto> _itens = [];
  List<String> _tiposQuantidade = List<String>.from(_tiposPadrao);
  String _tipoSelecionado = 'UN';
  final Map<String, bool> _categoriasExpandidas = {};

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  @override
  void dispose() {
    _controladorItens.dispose();
    _controladorCategoria.dispose();
    _controladorNovoTipo.dispose();
    _focoCampoItens.dispose();
    super.dispose();
  }

  Future<void> _carregarDados() async {
    final prefs = await SharedPreferences.getInstance();

    final tiposSalvos = prefs.getStringList(_chaveTiposQtd);
    if (tiposSalvos != null && tiposSalvos.isNotEmpty) {
      setState(() {
        _tiposQuantidade = tiposSalvos;
        if (!_tiposQuantidade.contains(_tipoSelecionado)) {
          _tipoSelecionado = _tiposQuantidade.first;
        }
      });
    }

    final bruto = prefs.getString(_chaveLista);
    if (bruto != null && bruto.isNotEmpty) {
      try {
        final decoded = jsonDecode(bruto) as List<dynamic>;
        setState(() {
          _itens = decoded
              .map((e) => ItemProduto.fromMap(Map<String, dynamic>.from(e as Map)))
              .toList();
          for (final item in _itens) {
            _categoriasExpandidas.putIfAbsent(item.categoria, () => true);
          }
        });
      } catch (_) {}
    }
  }

  Future<void> _salvarItens() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _chaveLista,
      jsonEncode(_itens.map((e) => e.toMap()).toList()),
    );
  }

  Future<void> _salvarTiposQuantidade() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_chaveTiposQtd, _tiposQuantidade);
  }

  String _formatarQuantidade(double qtd) {
    if (qtd == qtd.roundToDouble()) {
      return qtd.toInt().toString();
    }
    return qtd.toStringAsFixed(1).replaceAll('.', ',');
  }

  void _adicionarItem() {
    final nome = _controladorItens.text.trim();
    if (nome.isEmpty) return;

    final categoriaBruta = _controladorCategoria.text.trim();
    final categoria = categoriaBruta.isEmpty ? 'Geral' : categoriaBruta;

    final indiceExistente = _itens.indexWhere(
      (item) =>
          item.nome.toLowerCase() == nome.toLowerCase() &&
          item.categoria.toLowerCase() == categoria.toLowerCase() &&
          item.tipoQuantidade == _tipoSelecionado,
    );

    setState(() {
      _categoriasExpandidas.putIfAbsent(categoria, () => true);
      if (indiceExistente != -1) {
        final atual = _itens[indiceExistente];
        _itens[indiceExistente] = atual.copyWith(quantidade: atual.quantidade + 1);
      } else {
        _itens.insert(
          0,
          ItemProduto(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            nome: nome,
            categoria: categoria,
            tipoQuantidade: _tipoSelecionado,
            quantidade: 1,
          ),
        );
      }
      _controladorItens.clear();
    });
    _salvarItens();
  }

  void _ativarEntradaPorMicrofone() {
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

  void _alterarQuantidadeItem(ItemProduto alvo, double delta) {
    final indice = _itens.indexWhere((i) => i.id == alvo.id);
    if (indice == -1) return;

    final passo = (alvo.tipoQuantidade == 'KG' || alvo.tipoQuantidade == 'L')
        ? (delta > 0 ? 0.5 : -0.5)
        : delta;
    final novaQtd = alvo.quantidade + passo;
    if (novaQtd < 0) return;

    setState(() {
      _itens[indice] = alvo.copyWith(quantidade: novaQtd);
    });
    _salvarItens();
  }

  void _removerItem(ItemProduto alvo) {
    setState(() {
      _itens.removeWhere((i) => i.id == alvo.id);
    });
    _salvarItens();
  }

  void _adicionarTipoQuantidade() {
    final novo = _controladorNovoTipo.text.trim().toUpperCase();
    if (novo.isEmpty) return;

    if (!_tiposQuantidade.contains(novo)) {
      setState(() {
        _tiposQuantidade.add(novo);
        _tipoSelecionado = novo;
        _controladorNovoTipo.clear();
      });
      _salvarTiposQuantidade();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tipo "$novo" adicionado.')),
      );
    }
  }

  Widget _construirAbaLista(BuildContext context) {
    const branco = Color(0xFFFFFFFF);
    const cinzaClaro = Color(0xFFF4F4F5);
    const cinzaBorda = Color(0xFFD4D4D8);
    const cinzaTexto = Color(0xFF52525B);
    const vermelho = Color(0xFFDC2626);

    final Map<String, List<ItemProduto>> agrupados = {};
    for (final item in _itens) {
      agrupados.putIfAbsent(item.categoria, () => []).add(item);
    }
    final categoriasOrdenadas = agrupados.keys.toList();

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
                      onSubmitted: (_) => _adicionarItem(),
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
                    onPressed: _ativarEntradaPorMicrofone,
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
                    onPressed: _adicionarItem,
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
                      value: _tiposQuantidade.contains(_tipoSelecionado)
                          ? _tipoSelecionado
                          : _tiposQuantidade.first,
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
                      items: _tiposQuantidade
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
                        if (valor != null) {
                          setState(() => _tipoSelecionado = valor);
                        }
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
          child: categoriasOrdenadas.isEmpty
              ? const Center(
                  child: Text(
                    'Nenhum item na lista.\nAdicione pelo campo Itens.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: cinzaTexto),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: categoriasOrdenadas.length,
                  itemBuilder: (context, idxCategoria) {
                    final categoria = categoriasOrdenadas[idxCategoria];
                    final itensCategoria = agrupados[categoria]!;
                    final expandida = _categoriasExpandidas[categoria] ?? true;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: branco,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: cinzaBorda),
                      ),
                      child: Theme(
                        data: Theme.of(context).copyWith(
                          dividerColor: Colors.transparent,
                        ),
                        child: ExpansionTile(
                          key: PageStorageKey('cat_$categoria'),
                          initiallyExpanded: expandida,
                          onExpansionChanged: (aberta) {
                            setState(() => _categoriasExpandidas[categoria] = aberta);
                          },
                          iconColor: vermelho,
                          collapsedIconColor: cinzaTexto,
                          title: Text(
                            '$categoria (${itensCategoria.length})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          children: itensCategoria.map((item) {
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(12, 0, 8, 10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: cinzaClaro,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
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
                                      onPressed: () => _alterarQuantidadeItem(item, -1),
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
                                      onPressed: () => _alterarQuantidadeItem(item, 1),
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(Ico
