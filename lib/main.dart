import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_google.dart';
import 'itens.dart';
import 'listas_config.dart';
import 'menu_calc.dart';
import 'menu_config.dart';
import 'menu_listas.dart';
import 'tela_login.dart';

bool _firebasePronto = false;
final _regexEmoji = RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}]', unicode: true);

String chaveCategoria(String v) {
  final s = v.replaceAll(_regexEmoji, '').trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
  return s.isEmpty ? 'GERAL' : s;
}

String rotuloCategoria(String v) {
  final s = v.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
  return s.isEmpty ? 'GERAL' : s;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (!kIsWeb) {
      await Firebase.initializeApp();
      _firebasePronto = true;
    }
  } catch (_) {
    _firebasePronto = false;
  }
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
    if (salvo != null && mounted) setState(() => _temaEscuro = salvo);
  }

  Future<void> _alterarTema(bool escuro) async {
    setState(() => _temaEscuro = escuro);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_chaveTema, escuro);
  }

  ThemeData _montarTema(Brightness brilho) {
    const branco = Color(0xFFFFFFFF), fundoEscuro = Color(0xFF121214), supEscura = Color(0xFF1E1E22);
    const cinza = Color(0xFFF4F4F5), bordaClara = Color(0xFFD4D4D8), bordaEscura = Color(0xFF3F3F46), vermelho = Color(0xFFDC2626);
    final escuro = brilho == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brilho,
      scaffoldBackgroundColor: escuro ? fundoEscuro : branco,
      colorScheme: escuro
          ? const ColorScheme.dark(primary: vermelho, onPrimary: branco, surface: supEscura, onSurface: cinza, surfaceContainerHighest: supEscura, outlineVariant: bordaEscura)
          : const ColorScheme.light(primary: vermelho, onPrimary: branco, surface: branco, onSurface: Color(0xFF18181B), surfaceContainerHighest: cinza, outlineVariant: bordaClara),
      appBarTheme: AppBarTheme(
        backgroundColor: escuro ? supEscura : branco,
        foregroundColor: escuro ? cinza : const Color(0xFF18181B),
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: escuro ? bordaEscura : bordaClara)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Lista de Compras',
        debugShowCheckedModeBanner: false,
        theme: _montarTema(Brightness.light),
        darkTheme: _montarTema(Brightness.dark),
        themeMode: _temaEscuro ? ThemeMode.dark : ThemeMode.light,
        home: TelaPrincipal(temaEscuro: _temaEscuro, aoMudarTema: _alterarTema),
      );
}

class TelaPrincipal extends StatefulWidget {
  final bool temaEscuro;
  final ValueChanged<bool> aoMudarTema;
  const TelaPrincipal({super.key, required this.temaEscuro, required this.aoMudarTema});
  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  static const _chaveListas = 'lista_decompras_listas_v1', _chaveListaAtiva = 'lista_decompras_lista_ativa_v1', _chaveTiposQtd = 'lista_decompras_tipos_qtd_v1', _chaveIconesCats = 'lista_decompras_icones_cats_v1', _chaveOrdemCats = 'lista_decompras_ordem_cats_v1';
  AuthGoogle? _authGoogle;
  User? _usuarioAtual;
  bool _carregandoLogin = false;
  int _indiceAtual = 0;
  final _controladorNovoTipo = TextEditingController();
  Map<String, List<Itens>> _listas = {'Lista Principal': []};
  Map<String, Map<String, String>> _iconesPorLista = {};
  Map<String, List<String>> _ordemPorLista = {};
  String _listaAtiva = 'Lista Principal';
  List<String> _tiposQuantidade = ['UN', 'KG', 'L', 'GR', 'PCT', 'CX'];
  String _tipoSelecionado = 'UN';

  List<Itens> get _itens => _listas[_listaAtiva] ?? const [];
  set _itens(List<Itens> v) => _listas[_listaAtiva] = v;
  Map<String, String> get _iconesAtuais => _iconesPorLista[_listaAtiva] ?? const {};
  List<String> get _ordemAtual => _ordemPorLista[_listaAtiva] ?? const [];

  @override
  void initState() {
    super.initState();
    if (_firebasePronto) {
      final auth = AuthGoogle();
      _authGoogle = auth;
      _usuarioAtual = auth.usuarioAtual;
      auth.mudancasUsuario.listen((u) {
        if (mounted) setState(() => _usuarioAtual = u);
      });
    }
    _carregarDados();
  }

  @override
  void dispose() {
    _controladorNovoTipo.dispose();
    super.dispose();
  }

  Future<void> _abrirTelaLogin() async {
    final auth = _authGoogle;
    if (auth == null || _carregandoLogin) return;
    setState(() => _carregandoLogin = true);
    try {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TelaLogin(authGoogle: auth, aoEntrar: () {
        if (mounted) setState(() => _usuarioAtual = auth.usuarioAtual);
      })));
      if (mounted) setState(() => _usuarioAtual = auth.usuarioAtual);
    } finally {
      if (mounted) setState(() => _carregandoLogin = false);
    }
  }

  Future<void> _sairContaGoogle() async {
    final auth = _authGoogle;
    if (auth == null || _carregandoLogin) return;
    setState(() => _carregandoLogin = true);
    try {
      await auth.sairDaConta();
      if (!mounted) return;
      setState(() => _usuarioAtual = null);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sessão encerrada.')));
    } finally {
      if (mounted) setState(() => _carregandoLogin = false);
    }
  }

  Future<void> _carregarDados() async {
    final prefs = await SharedPreferences.getInstance();
    final tiposSalvos = prefs.getStringList(_chaveTiposQtd);
    if (tiposSalvos != null && tiposSalvos.isNotEmpty) {
      setState(() {
        _tiposQuantidade = tiposSalvos;
        if (!_tiposQuantidade.contains(_tipoSelecionado)) _tipoSelecionado = _tiposQuantidade.first;
      });
    }
    for (final (k, fn) in [
      (_chaveIconesCats, (String raw) {
        final dec = jsonDecode(raw) as Map<String, dynamic>;
        _iconesPorLista = dec.map((l, m) => MapEntry(l, m is Map ? m.map((a, b) => MapEntry(a.toString(), b.toString())) : <String, String>{}));
      }),
      (_chaveOrdemCats, (String raw) {
        final dec = jsonDecode(raw) as Map<String, dynamic>;
        _ordemPorLista = dec.map((l, a) => MapEntry(l, a is List ? a.map((e) => chaveCategoria(e.toString())).toList() : <String>[]));
      }),
    ]) {
      final raw = prefs.getString(k);
      if (raw != null && raw.isNotEmpty) {
        try {
          fn(raw);
        } catch (_) {}
      }
    }
    final ativaSalva = prefs.getString(_chaveListaAtiva), brutoListas = prefs.getString(_chaveListas);
    if (brutoListas != null && brutoListas.isNotEmpty) {
      try {
        final decoded = jsonDecode(brutoListas) as Map<String, dynamic>;
        final carregadas = <String, List<Itens>>{};
        decoded.forEach((nome, raw) {
          if (raw is List) carregadas[nome] = raw.map((e) => Itens.fromMap(Map<String, dynamic>.from(e as Map))).toList();
        });
        if (carregadas.isNotEmpty) {
          setState(() {
            _listas = carregadas;
            _listaAtiva = (ativaSalva != null && _listas.containsKey(ativaSalva)) ? ativaSalva : _listas.keys.first;
          });
        }
      } catch (_) {}
    }
  }

  Future<void> _salvarTudo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chaveListas, jsonEncode({for (final e in _listas.entries) e.key: e.value.map((i) => i.toMap()).toList()}));
    await prefs.setString(_chaveListaAtiva, _listaAtiva);
    await prefs.setStringList(_chaveTiposQtd, _tiposQuantidade);
    await prefs.setString(_chaveIconesCats, jsonEncode(_iconesPorLista));
    await prefs.setString(_chaveOrdemCats, jsonEncode(_ordemPorLista));
  }

  void _registrarRotulo(String lista, String rotulo) {
    final chave = chaveCategoria(rotulo);
    final mapa = Map<String, String>.from(_iconesPorLista[lista] ?? const {});
    mapa[chave] = rotuloCategoria(rotulo);
    _iconesPorLista[lista] = mapa;
  }

  void _salvarOrdemCategorias(List<String> ordem) {
    _ordemPorLista[_listaAtiva] = [for (final c in ordem) chaveCategoria(c)];
    _salvarTudo();
  }

  int _indiceAlvo(List<Itens> lista, Itens alvo) {
    if (alvo.id.isNotEmpty) {
      final idx = lista.indexWhere((i) => i.id == alvo.id);
      if (idx != -1) return idx;
    }
    return lista.indexWhere(
      (i) =>
          i.nome == alvo.nome &&
          chaveCategoria(i.categoria) == chaveCategoria(alvo.categoria) &&
          i.tipoQuantidade == alvo.tipoQuantidade &&
          i.quantidade == alvo.quantidade,
    );
  }

  void _adicionarItem({required String nome, required String categoria, required String tipoQuantidade}) {
    final chave = chaveCategoria(categoria);
    _registrarRotulo(_listaAtiva, categoria);
    final lista = List<Itens>.from(_itens);
    final idx = lista.indexWhere((i) => i.nome.trim().toLowerCase() == nome.trim().toLowerCase() && chaveCategoria(i.categoria) == chave);
    setState(() {
      if (idx != -1) {
        final atual = lista[idx];
        lista[idx] = atual.copyWith(categoria: chave, quantidade: atual.quantidade == 0 ? 1 : atual.quantidade + 1);
      } else {
        lista.insert(0, Itens(id: DateTime.now().microsecondsSinceEpoch.toString(), nome: nome, categoria: chave, tipoQuantidade: tipoQuantidade, quantidade: 1));
      }
      _itens = lista;
    });
    _salvarTudo();
  }

  void _alterarQuantidade(Itens alvo, double delta) {
    final lista = List<Itens>.from(_itens);
    final idx = _indiceAlvo(lista, alvo);
    if (idx == -1) return;
    final atual = lista[idx];
    final passo = (atual.tipoQuantidade == 'KG' || atual.tipoQuantidade == 'L') ? (delta > 0 ? 0.5 : -0.5) : delta;
    final novaQtd = (atual.quantidade + passo).clamp(0, double.infinity).toDouble();
    setState(() {
      lista[idx] = atual.copyWith(quantidade: novaQtd);
      _itens = lista;
    });
    _salvarTudo();
  }

  void _removerItem(Itens alvo) {
    final lista = List<Itens>.from(_itens);
    final idx = _indiceAlvo(lista, alvo);
    if (idx == -1) return;
    setState(() {
      lista.removeAt(idx);
      _itens = lista;
    });
    _salvarTudo();
  }

  void _renomearCategoria(String antiga, String nova) {
    final chAntiga = chaveCategoria(antiga), chNova = chaveCategoria(nova);
    final mapa = Map<String, String>.from(_iconesAtuais)..remove(chAntiga);
    mapa[chNova] = rotuloCategoria(nova);
    _iconesPorLista[_listaAtiva] = mapa;
    final ord = List<String>.from(_ordemAtual);
    final idx = ord.indexOf(chAntiga);
    if (idx != -1) {
      ord[idx] = chNova;
      _ordemPorLista[_listaAtiva] = ord;
    }
    setState(() => _itens = _itens.map((i) => chaveCategoria(i.categoria) == chAntiga ? i.copyWith(categoria: chNova) : i).toList());
    _salvarTudo();
  }

  void _moverItemCategoria(Itens alvo, String novaCategoria) {
    final chNova = chaveCategoria(novaCategoria);
    _registrarRotulo(_listaAtiva, novaCategoria);
    final lista = List<Itens>.from(_itens);
    final idx = _indiceAlvo(lista, alvo);
    if (idx == -1) return;
    setState(() {
      lista[idx] = lista[idx].copyWith(categoria: chNova);
      _itens = lista;
    });
    _salvarTudo();
  }

  void _reordenarItem(Itens arrastado, Itens? alvo, String categoriaDestino) {
    final chDest = chaveCategoria(categoriaDestino);
    _registrarRotulo(_listaAtiva, categoriaDestino);
    final lista = List<Itens>.from(_itens);
    final fromIdx = _indiceAlvo(lista, arrastado);
    if (fromIdx == -1) return;
    final movido = lista.removeAt(fromIdx).copyWith(categoria: chDest);
    final outros = lista.where((i) => chaveCategoria(i.categoria) != chDest).toList();
    final daCat = lista.where((i) => chaveCategoria(i.categoria) == chDest).toList();
    final idxAlvo = alvo == null ? daCat.length : _indiceAlvo(daCat, alvo);
    daCat.insert(idxAlvo < 0 ? daCat.length : idxAlvo, movido);
    setState(() => _itens = [...outros, ...daCat]);
    _salvarTudo();
  }

  void _editarItem(Itens alvo, String novoNome, String novoTipo, {double? novaQuantidade}) {
    final lista = List<Itens>.from(_itens);
    final idx = _indiceAlvo(lista, alvo);
    final qtd = (novaQuantidade ?? alvo.quantidade).clamp(0, double.infinity).toDouble();
    setState(() {
      if (idx != -1) {
        lista[idx] = lista[idx].copyWith(nome: novoNome, tipoQuantidade: novoTipo, quantidade: qtd);
      } else {
        lista.insert(0, alvo.copyWith(nome: novoNome, tipoQuantidade: novoTipo, quantidade: qtd));
      }
      _itens = lista;
    });
    _salvarTudo();
  }

  void _adicionarTipo() {
    final novo = _controladorNovoTipo.text.trim().toUpperCase();
    if (novo.isEmpty || _tiposQuantidade.contains(novo)) return;
    setState(() {
      _tiposQuantidade.add(novo);
      _tipoSelecionado = novo;
      _controladorNovoTipo.clear();
    });
    _salvarTudo();
  }

  void _importarJson(Map<String, dynamic> dados) {
    final res = ListasConfig.montarListaDeJson(dados, _tiposQuantidade);
    if (res == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('JSON deve conter "nomeLista" e "categorias".')));
      return;
    }
    final mapaIcones = <String, String>{}, ordemJson = <String>[];
    final catsJson = dados['categorias'];
    if (catsJson is Map) {
      for (final k in catsJson.keys) {
        final rot = rotuloCategoria(k.toString()), ch = chaveCategoria(rot);
        mapaIcones[ch] = rot;
        if (!ordemJson.contains(ch)) ordemJson.add(ch);
      }
    }
    for (final item in res.itens) {
      final rot = rotuloCategoria(item.categoria), ch = chaveCategoria(rot);
      mapaIcones.putIfAbsent(ch, () => rot);
      if (!ordemJson.contains(ch)) ordemJson.add(ch);
    }
    setState(() {
      _tiposQuantidade = res.novosTipos;
      _listas[res.nomeLista] = res.itens.map((i) => i.copyWith(categoria: chaveCategoria(i.categoria))).toList();
      _iconesPorLista[res.nomeLista] = mapaIcones;
      _ordemPorLista[res.nomeLista] = ordemJson;
      _listaAtiva = res.nomeLista;
      _indiceAtual = 0;
    });
    _salvarTudo();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lista "${res.nomeLista}" criada.')));
  }

  void _abrirListas() => ListasConfig.abrirDialogoGerenciarListas(
        context: context,
        listas: _listas,
        listaAtiva: _listaAtiva,
        aoSelecionarLista: (nome) {
          setState(() => _listaAtiva = nome);
          _salvarTudo();
        },
        aoCriarLista: (nome) {
          setState(() {
            _listas.putIfAbsent(nome, () => []);
            _listaAtiva = nome;
          });
          _salvarTudo();
        },
        aoRenomearLista: (antigo, novo) {
          setState(() {
            final itensMovidos = _listas.remove(antigo) ?? [];
            _listas[novo] = itensMovidos;
            final ic = _iconesPorLista.remove(antigo);
            if (ic != null) _iconesPorLista[novo] = ic;
            final ord = _ordemPorLista.remove(antigo);
            if (ord != null) _ordemPorLista[novo] = ord;
            if (_listaAtiva == antigo) _listaAtiva = novo;
          });
          _salvarTudo();
        },
        aoExcluirLista: (nome) {
          if (_listas.length <= 1) return;
          setState(() {
            _listas.remove(nome);
            _iconesPorLista.remove(nome);
            _ordemPorLista.remove(nome);
            if (_listaAtiva == nome) _listaAtiva = _listas.keys.first;
          });
          _salvarTudo();
        },
      );

  @override
  Widget build(BuildContext context) {
    final telas = [
      MenuListas(
        key: ValueKey('lista_$_listaAtiva'),
        itens: _itens,
        iconesCategorias: _iconesAtuais,
        ordemCategoriasSalva: _ordemAtual,
        aoReordenarCategorias: _salvarOrdemCategorias,
        tiposQuantidade: _tiposQuantidade,
        tipoSelecionado: _tipoSelecionado,
        aoMudarTipo: (v) => setState(() => _tipoSelecionado = v),
        aoAdicionarItem: _adicionarItem,
        aoAlterarQuantidade: _alterarQuantidade,
        aoRemoverItem: _removerItem,
        aoRenomearCategoria: _renomearCategoria,
        aoMoverItemCategoria: _moverItemCategoria,
        aoReordenarItem: _reordenarItem,
        aoEditarItem: _editarItem,
      ),
      const menu_calc(),
      MenuConfig(
        tiposQuantidade: _tiposQuantidade,
        controladorNovoTipo: _controladorNovoTipo,
        aoAdicionarTipo: _adicionarTipo,
        itens: _itens,
        temaEscuro: widget.temaEscuro,
        aoMudarTema: widget.aoMudarTema,
        aoForcarSincronizacao: () async {
          await _salvarTudo();
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sincronização concluída.')));
        },
        aoImportarJson: _importarJson,
        aoRenomearCategoria: _renomearCategoria,
        aoEditarItem: (item, nome, tipo, {novaQuantidade}) => _editarItem(item, nome, tipo, novaQuantidade: novaQuantidade),
        aoRemoverItem: _removerItem,
        aoLogoff: _sairContaGoogle,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Lista de Compras', style: TextStyle(fontWeight: FontWeight.w700)),
          Text(_listaAtiva, style: const TextStyle(fontSize: 12)),
        ]),
        actions: [
          IconButton(onPressed: _carregandoLogin ? null : _abrirTelaLogin, tooltip: _usuarioAtual != null ? 'Conta conectada' : 'Entrar com Google', icon: Icon(_usuarioAtual != null ? Icons.account_circle : Icons.login)),
          IconButton(onPressed: _abrirListas, tooltip: 'Gerenciar listas', icon: const Icon(Icons.playlist_add_check)),
        ],
      ),
      body: telas[_indiceAtual],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant, width: 1))),
        child: NavigationBar(
          selectedIndex: _indiceAtual,
          onDestinationSelected: (i) => setState(() => _indiceAtual = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.checklist_outlined), selectedIcon: Icon(Icons.checklist), label: 'Lista'),
            NavigationDestination(icon: Icon(Icons.calculate_outlined), selectedIcon: Icon(Icons.calculate), label: 'Calculadora'),
            NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Configurações'),
          ],
        ),
      ),
    );
  }
}
