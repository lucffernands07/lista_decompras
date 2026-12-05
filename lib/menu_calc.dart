import 'package:flutter/material.dart';

class menu_calc extends StatefulWidget {
  const menu_calc({super.key});

  @override
  State<menu_calc> createState() => _menu_calcState();
}

class _menu_calcState extends State<menu_calc> {
  String _expressao = '';
  String _resultado = '0';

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

  double? _avaliarExpressao(String expr) {
    final limpa = expr.replaceAll(' ', '');
    if (limpa.isEmpty) return 0;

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

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
