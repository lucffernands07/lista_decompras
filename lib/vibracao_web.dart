import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'dart:js_interop';

@JS('navigator.vibrate')
external JSPromise? _jsVibrate(JSAny pattern);

Future<void> vibrarTecla({int ms = 12}) async {
  if (!kIsWeb) {
    await HapticFeedback.selectionClick();
    return;
  }
  try {
    _jsVibrate(ms.toJS);
  } catch (_) {}
}
