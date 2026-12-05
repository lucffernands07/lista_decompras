import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class menu_calc extends StatefulWidget {
  const menu_calc({super.key});

  @override
  State<menu_calc> createState() => _menu_calcState();
}

class _menu_calcState extends State<menu_calc> {
  static const _chaveEstado = 'lista_decompras_calc_estado_v1';
  static const _chaveHistorico = 'lista_decompras_calc_historico_v1';
  static const _operadores = ['+', '-', '*', '/'];

  final ScrollController _scrollExpr = ScrollController();
  String _expressao = '';
  String _resultado = '0';
  List<String> _historico = [];

  @override
  void initState() {
    super.initState();
    _carregarEstado();
  }

  @override
  void dispose() {
    _scrollExpr.dispose();
    super.dispose();
  }

  Future<void> _carregarEstado() async {
    final prefs = await SharedPreferences.getInstance();
    final hist = prefs.getStringList(_chaveHistorico) ?? const [];
    final bruto = prefs.getString(_chaveEstado);
    String expr = '';
    String res = '0';
    if (bruto != null && bruto.isNotEmpty) {
      try {
        final map = jsonDecode(bruto) as Map<String, dynamic>;
        expr = (map['expressao'] as String?) ?? '';
        res = (map['resultado'] as String?) ?? '0';
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _historico = hist.take(3).toList();
      _expressao = expr;
      _resultado = res;
    });
    _rolarParaFim();
  }

  Future<void> _salvarEstado({bool registrarTotal = false}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _chaveEstado,
      jsonEncode({'expressao': _expressao, 'resultado': _resultado}),
    );
    if (registrarTotal &&
        _resultado != 'Erro' &&
        double.tryParse(_resultado) != null) {
      final atualizado = [
        _resultado,
        ..._historico.where((v) => v != _resultado),
      ].take(3).toList();
      _historico = atualizado;
      await prefs.setStringList(_chaveHistorico, atualizado);
    }
  }

  void _rolarParaFim() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollExpr.hasClients) {
        _scrollExpr.jumpTo(_scrollExpr.position.maxScrollExtent);
      }
    });
  }

  String _formatarNumero(double valor) {
    if (valor.isNaN || valor.isInfinite) return 'Erro';
    final arredondado = double.parse(valor.toStringAsFixed(6));
    if (arredondado == arredondado.roundToDouble()) {
      return arredondado.toInt().toString();
    }
    return arredondado
        .toString()
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  double? _avaliarExpressao(
    String expr, {
    bool ignorarOperadorFinal = false,
  }) {
    var limpa = expr.replaceAll(' ', '');
    if (limpa.isEmpty) return 0;

    if (ignorarOperadorFinal) {
      while (limpa.isNotEmpty &&
          ['+', '-', '*', '/', '('].contains(limpa[limpa.length - 1])) {
        limpa = limpa.substring(0, limpa.length - 1);
      }
      if (limpa.isEmpty) return 0;
    } else if (['+', '-', '*', '/', '.'].contains(limpa[limpa.length - 1])) {
      return null;
    }

    final abertos = '('.allMatches(limpa).length;
    final fechados = ')'.allMatches(limpa).length;
    final balanceada =
        fechados > abertos ? limpa : '$limpa${')' * (abertos - fechados)}';

    final tokens = <String>[];
    final buffer = StringBuffer();

    for (var i = 0; i < balanceada.length; i++) {
      final ch = balanceada[i];
      final ehDigitoOuPonto = RegExp(r'[0-9.]').hasMatch(ch);
      final ehMenosUnario = ch == '-' &&
          (tokens.isEmpty ||
              ['+', '-', '*', '/', '('].contains(tokens.last)) &&
          buffer.isEmpty;

      if (ehDigitoOuPonto || ehMenosUnario) {
        buffer.write(ch);
      } else {
        if (buffer.isNotEmpty) {
          tokens.add(buffer.toString());
          buffer.clear();
        }
        if (ch == '(' &&
            tokens.isNotEmpty &&
            (double.tryParse(tokens.last) != null || tokens.last == ')')) {
          tokens.add('*');
        }
        tokens.add(ch);
      }
    }
    if (buffer.isNotEmpty) tokens.add(buffer.toString());
    if (tokens.isEmpty) return 0;

    final saida = <String>[];
    final operadores = <String>[];
    const precedencia = {'+': 1, '-': 1, '*': 2, '/': 2};

    for (final t in tokens) {
      if (double.tryParse(t) != null) {
        saida.add(t);
      } else if (t == '(') {
        operadores.add(t);
      } else if (t == ')') {
        while (operadores.isNotEmpty && operadores.last != '(') {
          saida.add(operadores.removeLast());
        }
        if (operadores.isEmpty) return null;
        operadores.removeLast();
      } else if (precedencia.containsKey(t)) {
        while (operadores.isNotEmpty &&
            precedencia.containsKey(operadores.last) &&
            precedencia[operadores.last]! >= precedencia[t]!) {
          saida.add(operadores.removeLast());
        }
        operadores.add(t);
      } else {
        return null;
      }
    }

    while (operadores.isNotEmpty) {
      final op = operadores.removeLast();
      if (op == '(') return null;
      saida.add(op);
    }

    final pilha = <double>[];
    for (final item in saida) {
      final num = double.tryParse(item);
      if (num != null) {
        pilha.add(num);
      } else {
        if (pilha.length < 2) return null;
        final b = pilha.removeLast();
        final a = pilha.removeLast();
        if (item == '+') {
          pilha.add(a + b);
        } else if (item == '-') {
          pilha.add(a - b);
        } else if (item == '*') {
          pilha.add(a * b);
        } else if (item == '/') {
          if (b == 0) return null;
          pilha.add(a / b);
        }
      }
    }

    return pilha.length == 1 ? pilha.first : null;
  }

  void _adicionarTexto(String texto) {
    setState(() {
      if (_expressao == 'Erro') _expressao = '';

      final ehSinal = _operadores.contains(texto);
      if (ehSinal && _expressao.isNotEmpty) {
        final ultimo = _expressao[_expressao.length - 1];
        if (_operadores.contains(ultimo)) {
          _expressao = _expressao.substring(0, _expressao.length - 1) + texto;
        } else {
          _expressao += texto;
        }
        final val = _avaliarExpressao(_expressao, ignorarOperadorFinal: true);
        _resultado = val == null ? 'Erro' : _formatarNumero(val);
        _salvarEstado(registrarTotal: val != null);
      } else {
        _expressao += texto;
        _salvarEstado(registrarTotal: false);
      }
    });
    _rolarParaFim();
  }

  void _apagarDigito() {
    if (_expressao.isEmpty) return;
    setState(() {
      _expressao = _expressao.substring(0, _expressao.length - 1);
      _salvarEstado(registrarTotal: false);
    });
    _rolarParaFim();
  }

  void _limparTudo() {
    setState(() {
      _expressao = '';
      _resultado = '0';
    });
    _salvarEstado(registrarTotal: false);
  }

  void _calcularIgual() {
    if (_expressao.isEmpty) return;
    final val = _avaliarExpressao(_expressao, ignorarOperadorFinal: false);
    setState(() {
      if (val == null) {
        _resultado = 'Erro';
      } else {
        final formatado = _formatarNumero(val);
        _resultado = formatado;
        _expressao = formatado;
      }
    });
    _salvarEstado(registrarTotal: val != null);
    _rolarParaFim();
  }

  void _usarTotalDoHistorico(String valor) {
    setState(() {
      _expressao = valor;
      _resultado = valor;
    });
    _salvarEstado(registrarTotal: false);
    _rolarParaFim();
  }

  Future<void> _abrirHistorico() async {
    final escolhido = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('HISTÓRICO DE TOTAIS'),
        content: _historico.isEmpty
            ? const Text('Nenhum total registrado ainda.')
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < _historico.length; i++)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        _historico[i],
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: i == 0 ? const Text('mais recente') : null,
                      trailing: FilledButton.tonal(
                        onPressed: () => Navigator.of(ctx).pop(_historico[i]),
                        child: const Text('USAR'),
                      ),
                    ),
                ],
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('FECHAR'),
          ),
        ],
      ),
    );
    if (escolhido != null) {
      _usarTotalDoHistorico(escolhido);
    }
  }

  Widget _botao(
    String rotulo, {
    required Color fundo,
    required Color texto,
    required VoidCallback aoTocar,
    int flex = 1,
  }) {
    return Expanded(
      flex: flex,
      child: SizedBox(
        height: 58,
        child: FilledButton(
          onPressed: aoTocar,
          style: FilledButton.styleFrom(
            backgroundColor: fundo,
            foregroundColor: texto,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            padding: EdgeInsets.zero,
            textStyle: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          child: Text(rotulo),
        ),
      ),
    );
  }

  Widget _linhaBotoes(List<Widget> botoes) {
    return Row(
      children: [
        for (var i = 0; i < botoes.length; i++) ...[
          botoes[i],
          if (i < botoes.length - 1) const SizedBox(width: 10),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final corVisor = escuro ? const Color(0xFF1E222B) : const Color(0xFFF3F5F9);
    final corNumero = escuro ? const Color(0xFF2B303C) : const Color(0xFFE9EEF5);
    const corBotaoC = Color(0xFF27272A);
    const corTextoBotaoC = Colors.white;
    final corAcao = escuro ? const Color(0xFF4A252B) : const Color(0xFFFFE2E6);
    final corTextoAcao =
        escuro ? const Color(0xFFFFB3BE) : const Color(0xFFB4233C);
    final corParentese =
        escuro ? const Color(0xFF213A4A) : const Color(0xFFDDF1FF);
    final corTextoPar =
        escuro ? const Color(0xFF9CD7FF) : const Color(0xFF0B5A8A);
    const corOperador = Color(0xFF111111);
    const corIgual = Color(0xFF2563EB);
    const corMais = Color(0xFF16A34A);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                decoration: BoxDecoration(
                  color: corVisor,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: SizedBox(
                        width: double.infinity,
                        child: SingleChildScrollView(
                          controller: _scrollExpr,
                          child: Align(
                            alignment: Alignment.topRight,
                            child: Text(
                              _expressao.isEmpty ? ' ' : _expressao,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 19,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: _abrirHistorico,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Histórico',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            _resultado,
                            maxLines: 1,
                            textAlign: TextAlign.right,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            _linhaBotoes([
              _botao('C', fundo: corBotaoC, texto: corTextoBotaoC, aoTocar: _limparTudo),
              _botao('⌫', fundo: corAcao, texto: corTextoAcao, aoTocar: _apagarDigito),
              _botao('(', fundo: corParentese, texto: corTextoPar, aoTocar: () => _adicionarTexto('(')),
              _botao(')', fundo: corParentese, texto: corTextoPar, aoTocar: () => _adicionarTexto(')')),
            ]),
            const SizedBox(height: 8),
            _linhaBotoes([
              _botao('7', fundo: corNumero, texto: Theme.of(context).colorScheme.onSurface, aoTocar: () => _adicionarTexto('7')),
              _botao('8', fundo: corNumero, texto: Theme.of(context).colorScheme.onSurface, aoTocar: () => _adicionarTexto('8')),
              _botao('9', fundo: corNumero, texto: Theme.of(context).colorScheme.onSurface, aoTocar: () => _adicionarTexto('9')),
              _botao('/', fundo: corOperador, texto: Colors.white, aoTocar: () => _adicionarTexto('/')),
            ]),
            const SizedBox(height: 8),
            _linhaBotoes([
              _botao('4', fundo: corNumero, texto: Theme.of(context).colorScheme.onSurface, aoTocar: () => _adicionarTexto('4')),
              _botao('5', fundo: corNumero, texto: Theme.of(context).colorScheme.onSurface, aoTocar: () => _adicionarTexto('5')),
              _botao('6', fundo: corNumero, texto: Theme.of(context).colorScheme.onSurface, aoTocar: () => _adicionarTexto('6')),
              _botao('*', fundo: corOperador, texto: Colors.white, aoTocar: () => _adicionarTexto('*')),
            ]),
            const SizedBox(height: 8),
            _linhaBotoes([
              _botao('1', fundo: corNumero, texto: Theme.of(context).colorScheme.onSurface, aoTocar: () => _adicionarTexto('1')),
              _botao('2', fundo: corNumero, texto: Theme.of(context).colorScheme.onSurface, aoTocar: () => _adicionarTexto('2')),
              _botao('3', fundo: corNumero, texto: Theme.of(context).colorScheme.onSurface, aoTocar: () => _adicionarTexto('3')),
              _botao('-', fundo: corOperador, texto: Colors.white, aoTocar: () => _adicionarTexto('-')),
            ]),
            const SizedBox(height: 8),
            _linhaBotoes([
              _botao('0', fundo: corNumero, texto: Theme.of(context).colorScheme.onSurface, aoTocar: () => _adicionarTexto('0')),
              _botao('.', fundo: corNumero, texto: Theme.of(context).colorScheme.onSurface, aoTocar: () => _adicionarTexto('.')),
              _botao('=', fundo: corIgual, texto: Colors.white, aoTocar: _calcularIgual, flex: 2),
            ]),
            const SizedBox(height: 8),
            _linhaBotoes([
              _botao('+', fundo: corMais, texto: Colors.white, aoTocar: () => _adicionarTexto('+')),
            ]),
          ],
        ),
      ),
    );
  }
}
