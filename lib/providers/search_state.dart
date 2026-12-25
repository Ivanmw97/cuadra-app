import 'package:flutter_riverpod/flutter_riverpod.dart';

// La búsqueda de Movimientos vive dentro de la pantalla, no en una ruta: este estado solo sirve para que la barra flotante se aparte
// mientras está activa, como con las hojas de crear.
class MovementSearchActiveNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool active) => state = active;
}

final movementSearchActiveProvider = NotifierProvider<MovementSearchActiveNotifier, bool>(MovementSearchActiveNotifier.new);
