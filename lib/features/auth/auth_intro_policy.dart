import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';

// La secuencia del acceso se ve cada vez que la app se abre sin sesión, también si Android mantiene el proceso vivo tras pulsar atrás.
// Solo se omite al cerrar sesión desde dentro de la app. Vive en memoria: nada se guarda en disco.
class AuthIntroPolicy {
  static bool suppressed = false;

  // Sube cuando la app vuelve a primer plano tras haber estado en segundo: el acceso, si está montado, rehace entera su secuencia.
  static final epoch = ValueNotifier<int>(0);

  static bool _wasBackgrounded = false;

  // Al pasar a segundo plano solo se anota; el acceso sigue visible tal cual hasta volver, para que nunca se vea un estado a medias.
  static void backgrounded() {
    suppressed = false;
    _wasBackgrounded = true;
  }

  static void resumed() {
    if (!_wasBackgrounded) return;
    _wasBackgrounded = false;
    epoch.value++;
  }

  static void reset() {
    suppressed = false;
    _wasBackgrounded = false;
  }
}

// Vive en la raíz de la app, por encima del router, así que no se destruye al cambiar de pantalla. Reinicia la marca cuando la app
// pasa a segundo plano o se destruye, y la activa al cerrar sesión estando dentro.
class AuthIntroObserver extends ConsumerStatefulWidget {
  const AuthIntroObserver({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AuthIntroObserver> createState() => _AuthIntroObserverState();
}

class _AuthIntroObserverState extends ConsumerState<AuthIntroObserver> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.listenManual(authStateProvider, (previous, next) {
      if (previous?.value != null && next.value == null) AuthIntroPolicy.suppressed = true;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        AuthIntroPolicy.backgrounded();
      case AppLifecycleState.resumed:
        AuthIntroPolicy.resumed();
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AuthIntroPolicy.reset();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
