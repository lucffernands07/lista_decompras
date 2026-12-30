import 'dart:js_interop';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

@JS('vibrarLista')
external void _jsVibrarLista(int ms);

class Hapticos {
  static void _pulso(int ms, Future<void> Function() nativo) {
    if (!kIsWeb) {
      nativo();
      return;
    }
    try {
      _jsVibrarLista(ms);
    } catch (_) {}
  }

  /// Botões numéricos e de operação da calculadora
  static void teclaCalculadora({bool operador = false}) =>
      _pulso(operador ? 18 : 10, operador ? HapticFeedback.lightImpact : HapticFeedback.selectionClick);

  /// Botões + e - de quantidade do item
  static void quantidadeItem() => _pulso(12, HapticFeedback.selectionClick);

  /// Liberação para arrastar categoria ou item
  static void liberarArraste() => _pulso(24, HapticFeedback.mediumImpact);
}
