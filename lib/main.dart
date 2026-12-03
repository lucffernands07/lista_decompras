import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'itens.dart';
import 'menu_config.dart';
import 'menu_listas.dart';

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
  final TextEditingController _controladorNovoTipo = TextEditingController();

  List<Itens> _itens = [];
  List<String> _tiposQuantidade = List<String>.from(_tiposPadrao);
  String _tipoSelecionado = 'UN';

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  @override
  void dispose() {
    _controladorNovoTipo.dispose();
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
              .map((e) => Itens.fromMap(Map<String, dynamic>.from(e as Map)))
              .toList();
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

  void _adicionarItem({
    required String nome,
    required String categoria,
    required String tipoQuantidade,
  }) {
    final indiceExistente = _itens.indexWhere(
      (item) =>
          item.nome.toLowerCase() == nome.toLowerCase() &&
          item.categoria.toLowerCase() == categoria.toLowerCase() &&
          item.tipoQuantidade == tipoQuantidade,
    );

    setState(() {
      if (indiceExistente != -1) {
        final atual = _itens[indiceExistente];
        _itens[indiceExistente] = atual.copyWith(quantidade: atual.quantidade + 1);
      } else {
        _itens.insert(
          0,
          Itens(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            nome: nome,
            categoria: categoria,
            tipoQuantidade: tipoQuantidade,
            quantidade: 1,
          ),
        );
      }
    });
    _salvarItens();
  }

  void _alterarQuantidade(Itens alvo, double delta) {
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

  void _removerItem(Itens alvo) {
    setState(() {
      _itens.removeWhere((i) => i.id == alvo.id);
    });
    _salvarItens();
  }

  void _renomearCategoria(String categoriaAntiga, String categoriaNova) {
    setState(() {
      _itens = _itens
          .map(
            (item) => item.categoria == categoriaAntiga
                ? item.copyWith(categoria: categoriaNova)
                : item,
          )
          .toList();
    });
    _salvarItens();
  }

  void _moverItemCategoria(Itens alvo, String novaCategoria) {
    final indice = _itens.indexWhere((i) => i.id == alvo.id);
    if (indice == -1) return;

    setState(() {
      _itens[indice] = alvo.copyWith(categoria: novaCategoria);
    });
    _salvarItens();
  }

  void _editarItem(Itens alvo, String novoNome, String novoTipoQuantidade) {
    final indice = _itens.indexWhere((i) => i.id == alvo.id);
    if (indice == -1) return;

    setState(() {
      _itens[indice] = alvo.copyWith(
        nome: novoNome,
        tipoQuantidade: novoTipoQuantidade,
      );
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

  @override
  Widget build(BuildContext context) {
    final telas = [
      MenuListas(
        itens: _itens,
        tiposQuantidade: _tiposQuantidade,
        tipoSelecionado: _tipoSelecionado,
        aoMudarTipo: (novoTipo) => setState(() => _tipoSelecionado = novoTipo),
        aoAdicionarItem: _adicionarItem,
        aoAlterarQuantidade: _alterarQuantidade,
        aoRemoverItem: _removerItem,
        aoRenomearCategoria: _renomearCategoria,
        aoMoverItemCategoria: _moverItemCategoria,
        aoEditarItem: _editarItem,
      ),
      const Center(child: Text('Calculadora — próxima etapa')),
      MenuConfig(
        tiposQuantidade: _tiposQuantidade,
        controladorNovoTipo: _controladorNovoTipo,
        aoAdicionarTipo: _adicionarTipoQuantidade,
      ),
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
