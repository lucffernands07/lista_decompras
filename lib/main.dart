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
  final int quantidade;

  const ItemProduto({
    required this.id,
    required this.nome,
    required this.quantidade,
  });

  ItemProduto copyWith({int? quantidade, String? nome}) {
    return ItemProduto(
      id: id,
      nome: nome ?? this.nome,
      quantidade: quantidade ?? this.quantidade,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'nome': nome,
        'quantidade': quantidade,
      };

  factory ItemProduto.fromMap(Map<String, dynamic> map) => ItemProduto(
        id: map['id']?.toString() ?? '',
        nome: map['nome']?.toString() ?? '',
        quantidade: (map['quantidade'] as num?)?.toInt() ?? 1,
      );
}

class TelaPrincipal extends StatefulWidget {
  const TelaPrincipal({super.key});

  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  static const _chaveLista = 'lista_decompras_itens_v1';

  int _indiceAtual = 0;
  final TextEditingController _controladorItens = TextEditingController();
  final FocusNode _focoCampoItens = FocusNode();
  List<ItemProduto> _itens = [];

  @override
  void initState() {
    super.initState();
    _carregarItens();
  }

  @override
  void dispose() {
    _controladorItens.dispose();
    _focoCampoItens.dispose();
    super.dispose();
  }

  Future<void> _carregarItens() async {
    final prefs = await SharedPreferences.getInstance();
    final bruto = prefs.getString(_chaveLista);
    if (bruto == null || bruto.isEmpty) return;

    try {
      final decoded = jsonDecode(bruto) as List<dynamic>;
      setState(() {
        _itens = decoded
            .map((e) => ItemProduto.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList();
      });
    } catch (_) {}
  }

  Future<void> _salvarItens() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _chaveLista,
      jsonEncode(_itens.map((e) => e.toMap()).toList()),
    );
  }

  void _adicionarItem() {
    final texto = _controladorItens.text.trim();
    if (texto.isEmpty) return;

    final indiceExistente = _itens.indexWhere(
      (item) => item.nome.toLowerCase() == texto.toLowerCase(),
    );

    setState(() {
      if (indiceExistente != -1) {
        final atual = _itens[indiceExistente];
        _itens[indiceExistente] = atual.copyWith(quantidade: atual.quantidade + 1);
      } else {
        _itens.insert(
          0,
          ItemProduto(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            nome: texto,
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

  void _alterarQuantidade(int index, int delta) {
    final atual = _itens[index];
    final novaQtd = atual.quantidade + delta;
    if (novaQtd < 0) return;

    setState(() {
      _itens[index] = atual.copyWith(quantidade: novaQtd);
    });
    _salvarItens();
  }

  void _removerItem(int index) {
    setState(() {
      _itens.removeAt(index);
    });
    _salvarItens();
  }

  Widget _construirAbaLista(BuildContext context) {
    const branco = Color(0xFFFFFFFF);
    const cinzaClaro = Color(0xFFF4F4F5);
    const cinzaBorda = Color(0xFFD4D4D8);
    const cinzaTexto = Color(0xFF52525B);
    const vermelho = Color(0xFFDC2626);

    final totalUnidades = _itens.fold<int>(0, (soma, i) => soma + i.quantidade);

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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Produtos: ${_itens.length}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: cinzaTexto,
                    ),
                  ),
                  Text(
                    'Qtd. total: $totalUnidades',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: vermelho,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: cinzaBorda),
        Expanded(
          child: _itens.isEmpty
              ? const Center(
                  child: Text(
                    'Nenhum item na lista.\nAdicione pelo campo Itens.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: cinzaTexto),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _itens.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = _itens[index];
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: branco,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: cinzaBorda),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.nome,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _alterarQuantidade(index, -1),
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.remove_circle_outline),
                            color: cinzaTexto,
                            tooltip: 'Diminuir quantidade',
                          ),
                          Container(
                            constraints: const BoxConstraints(minWidth: 32),
                            alignment: Alignment.center,
                            child: Text(
                              '${item.quantidade}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: vermelho,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _alterarQuantidade(index, 1),
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.add_circle_outline),
                            color: vermelho,
                            tooltip: 'Aumentar quantidade',
                          ),
                          IconButton(
                            onPressed: () => _removerItem(index),
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.delete_outline),
                            color: cinzaTexto,
                            tooltip: 'Excluir item',
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final telas = [
      _construirAbaLista(context),
      const Center(child: Text('Calculadora — próxima etapa')),
      const Center(child: Text('Configurações — próxima etapa')),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Lista de Compras',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: telas[_indiceAtual],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indiceAtual,
        onDestinationSelected: (novoIndice) {
          setState(() => _indiceAtual = novoIndice);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist),
            label: 'Lista',
          ),
          NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate),
            label: 'Calculadora',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Configurações',
          ),
        ],
      ),
    );
  }
}
