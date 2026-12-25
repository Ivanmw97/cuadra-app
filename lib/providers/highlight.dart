import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

// Movimiento recién guardado: se resalta unos segundos en las listas para que se vea dónde ha caído.
class HighlightedMovementNotifier extends Notifier<String?> {
  Timer? _timer;

  @override
  String? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  void highlight(String id) {
    _timer?.cancel();
    state = id;
    _timer = Timer(const Duration(seconds: 3), () => state = null);
  }
}

final highlightedMovementProvider = NotifierProvider<HighlightedMovementNotifier, String?>(HighlightedMovementNotifier.new);
