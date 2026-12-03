import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'itens.dart';
import 'menu_config.dart';
import 'menu_listas.dart';

void main() {
  runApp(const ListaDeComprasApp());
}

class ListaDeComprasApp extends StatefulWidget {
  const ListaDeComprasApp({super.key});

  @override
  State<ListaDeComprasApp> createState() => _ListaDeComprasAppState();
}

class _ListaDeComprasAppState extends State<ListaDeComprasApp> {
  static const _chaveTema = 'lista_decompras_tema_escuro_v1';
  bool _temaEscuro = false;

  @override
  void initState() {
    super.initState();
    _carregarTema();
  }

  Future<void> _carregarTema() async {
    final prefs = await SharedPreferences.getInstance();
    final salvo = prefs.getBool(_chaveTema);
    if (salvo != null && mounted) {
      setState(() => _temaEscuro = salvo);
    }
  }

  Future<void> _alterarTema(bool escuro) async {
    setState(() => _temaEscuro = escuro);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_chaveTema, escuro);
  }

  @override
  Widget build(BuildContext context) {
    const branco = Color(0xFFFFFFFF);
    const fundoEscuro = Color(0xFF121214);
    const superficieEscura = Color(0xFF1E1E22);
    const cinzaClaro = Color(0xFFF4F4F5);
    const cinzaBordaClara = Color(0xFFD4D4D8);
    const cinzaBordaEscura = Color(0xFF3F3F46);
    const cinzaTextoClaro = Color(0xFF52525B);
    const cinzaTextoEscuro = Color(0xFFA1A1AA);
    const vermelho = Color(0xFFDC2626);

    final temaClaro = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: branco,
      colorScheme: const ColorScheme.light(
        primary: vermelho,
        onPrimary: branco,
        surface: branco,
        onSurface: Color(0xFF18181B),
        surfaceContainerHighest: cinzaClaro,
        outlineVariant: cinzaBordaClara,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: branco,
        foregroundColor: Color(0xFF18181B),
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: cinzaBordaClara)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: branco,
        indicatorColor: vermelho.withOpacity(0.12),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? vermelho : cinzaTextoClaro,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? vermelho : cinzaTextoClaro,
          );
        }),
      ),
    );

    final temaEscuroData = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: fundoEscuro,
      colorScheme: const ColorScheme.dark(
        primary: vermelho,
        onPrimary: branco,
        surface: superficieEscura,
        onSurface: Color(0xFFF4F4F5),
        surfaceContainerHighest: superficieEscura,
        outlineVariant: cinzaBordaEscura,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: superficieEscura,
        foregroundColor: Color(0xFFF4F4F5),
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: cinzaBordaEscura)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: superficieEscura,
        indicatorColor: vermelho.withOpacity(0.22),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? vermelho : cinzaTextoEscuro,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? vermelho : cinzaTextoEscuro,
          );
        }),
      ),
    );

    return MaterialApp(
      title: 'Lista de Compras',
      debugShowCheckedModeBanner: false,
      theme: temaClaro,
      darkTheme: temaEscuroData,
      themeMode: _temaEscuro ? ThemeMode.dark : ThemeMode.light,
      home: TelaPrincipal(
        temaEscuro: _temaEscuro,
        aoMudarTema: _alterarTema,
      ),
    );
  }
}

class TelaPrincipal extends StatefulWidget {
  final bool temaEscuro;
  final ValueChanged<bool> aoMudarTema;

  const TelaPrincipal({
    super.key,
    required this.temaEscuro,
    required this.aoMudarTema,
  });

  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  static const _chaveListas = 'lista_decompras_listas_v1';
  static const _chaveListaAtiva = 'lista_decompras_lista_ativa_v1';
  static const _chaveTiposQtd = 'lista_decompras_tipos_qtd_v1';
  static const List<String> _tiposPadrao = ['UN', 'KG', 'L', 'GR', 'PCT', 'CX'];

  int _indiceAtual = 0;
  final TextEditingController _controladorNovoTipo = TextEditingController();

  Map<String, List<Itens>> _listas = {'Lista Principal': []};
  String _listaAtiva = 'Lista Principal';
  List<String> _tiposQuantidade = List<String>.from(_tiposPadrao);
  String _tipoSelecionado = 'UN';

  List<Itens> get _itens => _listas[_listaAtiva] ?? const [];

  set _itens(List<Itens> novosItens) {
    _listas[_listaAtiva] = novosItens;
  }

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

    final ativaSalva = prefs.getString(_chaveListaAtiva);
    final brutoListas = prefs.getString(_chaveListas);

    if (brutoListas != null && brutoListas.isNotEmpty) {
      try {
        final decoded = jsonDecode(brutoListas) as Map<String, dynamic>;
        final carregadas = <String, List<Itens>>{};
        decoded.forEach((nomeLista, itensRaw) {
          if (itensRaw is List) {
            carregadas[nomeLista] = itensRaw
                .map((e) => Itens.fromMap(Map<String, dynamic>.from(e as Map)))
                .toList();
          }
        });
        if (carregadas.isNotEmpty) {
          setState(() {
            _listas = carregadas;
            _listaAtiva =
                (ativaSalva != null && _listas.containsKey(ativaSalva))
                    ? ativaSalva
                    : _listas.keys.first;
          });
        }
      } catch (_) {}
    }
  }

  Future<void> _salvarListas() async {
    final prefs = await SharedPreferences.getInstance();
    final serializavel = <String, dynamic>{};
    _listas.forEach((nome, lista) {
      serializavel[nome] = lista.map((e) => e.toMap()).toList();
    });
    await prefs.setString(_chaveListas, jsonEncode(serializavel));
    await prefs.setString(_chaveListaAtiva, _listaAtiva);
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
    final catNormalizada = categoria.trim().toUpperCase().isEmpty
        ? 'GERAL'
        : categoria.trim().toUpperCase();
    final atualLista = List<Itens>.from(_itens);
    final indiceExistente = atualLista.indexWhere(
      (item) =>
          item.nome.toLowerCase() == nome.toLowerCase() &&
          item.categoria.trim().toUpperCase() == catNormalizada &&
          item.tipoQuantidade == tipoQuantidade,
    );

    setState(() {
      if (indiceExistente != -1) {
        final atual = atualLista[indiceExistente];
        atualLista[indiceExistente] =
            atual.copyWith(quantidade: atual.quantidade + 1);
      } else {
        atualLista.insert(
          0,
          Itens(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            nome: nome,
            categoria: catNormalizada,
            tipoQuantidade: tipoQuantidade,
            quantidade: 1,
          ),
        );
      }
      _itens = atualLista;
    });
    _salvarListas();
  }

  void _alterarQuantidade(Itens alvo, double delta) {
    final atualLista = List<Itens>.from(_itens);
    final indice = atualLista.indexWhere((i) => i.id == alvo.id);
    if (indice == -1) return;

    final passo = (alvo.tipoQuantidade == 'KG' || alvo.tipoQuantidade == 'L')
        ? (delta > 0 ? 0.5 : -0.5)
        : delta;
    final novaQtd = alvo.quantidade + passo;
    if (novaQtd < 0) return;

    setState(() {
      atualLista[indice] = alvo.copyWith(quantidade: novaQtd);
      _itens = atualLista;
    });
    _salvarListas();
  }

  void _removerItem(Itens alvo) {
    final atualLista = List<Itens>.from(_itens)
      ..removeWhere((i) => i.id == alvo.id);
    setState(() => _itens = atualLista);
    _salvarListas();
  }

  void _renomearCategoria(String categoriaAntiga, String categoriaNova) {
    final novaCat = categoriaNova.trim().toUpperCase();
    if (novaCat.isEmpty) return;

    final atualLista = List<Itens>.from(_itens);
    final existeAntiga = atualLista.any(
      (i) => i.categoria.trim().toUpperCase() == categoriaAntiga.toUpperCase(),
    );

    setState(() {
      if (existeAntiga) {
        _itens = atualLista
            .map(
              (item) => item.categoria.trim().toUpperCase() ==
                      categoriaAntiga.toUpperCase()
                  ? item.copyWith(categoria: novaCat)
                  : item,
            )
            .toList();
      }
    });
    _salvarListas();
  }

  void _moverItemCategoria(Itens alvo, String novaCategoria) {
    final catUpper = novaCategoria.trim().toUpperCase();
    final atualLista = List<Itens>.from(_itens);
    final indice = atualLista.indexWhere((i) => i.id == alvo.id);
    if (indice == -1) return;

    setState(() {
      atualLista[indice] = alvo.copyWith(categoria: catUpper);
      _itens = atualLista;
    });
    _salvarListas();
  }

  void _editarItem(Itens alvo, String novoNome, String novoTipoQuantidade) {
    final atualLista = List<Itens>.from(_itens);
    final indice = atualLista.indexWhere((i) => i.id == alvo.id);
    setState(() {
      if (indice != -1) {
        atualLista[indice] = alvo.copyWith(
          nome: novoNome,
          tipoQuantidade: novoTipoQuantidade,
        );
      } else {
        atualLista.insert(
          0,
          alvo.copyWith(
            nome: novoNome,
            tipoQuantidade: novoTipoQuantidade,
          ),
        );
      }
      _itens = atualLista;
    });
    _salvarListas();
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

  Future<void> _forcarSincronizacao() async {
    await _salvarListas();
    await _salvarTiposQuantidade();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sincronização concluída.')),
    );
  }

  void _importarJsonNovaLista(Map<String, dynamic> dados) {
    final nomeBruto = (dados['nomeLista'] ?? dados['nome'] ?? 'Nova Lista')
        .toString()
        .trim();
    final nomeLista = nomeBruto.isEmpty ? 'Nova Lista' : nomeBruto;
    final categoriasMap = dados['categorias'];

    if (categoriasMap is! Map) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('JSON deve conter "nomeLista" e "categorias".'),
        ),
      );
      return;
    }
    
