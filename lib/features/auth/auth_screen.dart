import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/google_button.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/nav_metrics.dart';
import '../../core/ui/overlays.dart';
import '../../providers/auth_actions.dart';
import 'auth_decor.dart';
import 'auth_intro.dart';
import 'auth_intro_policy.dart';
import 'auth_layout.dart';
import 'auth_widgets.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> with SingleTickerProviderStateMixin {
  // Último bloque de la entrada: logo, tarjetas, titular, subtítulo, correo, contraseña, enlace, Entrar, separador con Google y pie.
  static const _last = 9;
  static final _millis = entranceMillis(_last);

  final _email = TextEditingController();
  final _password = TextEditingController();
  late final AnimationController _enter;
  bool _started = false;
  AuthIntroScope? _intro;
  VoidCallback? _detach;

  bool _showPassword = false;
  bool _loading = false;
  String? _formError;
  final _errors = <String, String>{};

  @override
  void initState() {
    super.initState();
    _enter = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _millis),
    );
    AuthIntroPolicy.epoch.addListener(_replay);
  }

  // Con la secuencia activa se rehace entera desde el fotograma 0; si no, se pinta el estado final completo. Nunca algo intermedio.
  void _play() {
    if (!AuthIntroPolicy.suppressed && !motionOff(context)) {
      _enter
        ..value = 0
        ..forward();
    } else {
      _enter.value = 1;
    }
  }

  void _replay() {
    // Con la intro encima, ella rehace la secuencia entera.
    if (mounted && !(_intro?.managed ?? false)) _play();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _intro = AuthIntroScope.maybeOf(context);
    if (_started) return;
    _started = true;
    final intro = _intro;
    if (intro != null && intro.managed) {
      intro.attach();
      _detach = intro.detach;
    } else {
      _play();
    }
  }

  @override
  void dispose() {
    AuthIntroPolicy.epoch.removeListener(_replay);
    _detach?.call();
    _enter.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool _validate() {
    final errors = <String, String>{};
    if (!emailPattern.hasMatch(_email.text.trim())) errors['email'] = 'Escribe un correo válido.';
    if (_password.text.isEmpty) errors['password'] = 'Escribe tu contraseña.';
    setState(() {
      _errors
        ..clear()
        ..addAll(errors);
      _formError = null;
    });
    return errors.isEmpty;
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _loading = true;
      _formError = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _formError = errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    if (!_validate()) return;
    await _run(() => ref.read(authActionsProvider).signIn(_email.text.trim(), _password.text));
  }

  Future<void> _forgot() => showAppSheet<void>(
    context,
    title: 'Recuperar contraseña',
    builder: (context) => ForgotPasswordForm(initialEmail: _email.text.trim()),
  );

  bool get _managed => _intro?.managed ?? false;

  Animation<double> get _entrance => _managed ? _intro!.form : _enter;

  Widget _rise(int index, Widget child) => AuthRise(index: index, animation: _entrance, totalMillis: _millis, child: child);

  Widget _inset(double horizontal, Widget child) => Padding(
    padding: EdgeInsets.symmetric(horizontal: horizontal),
    child: child,
  );

  List<Widget> _content(BuildContext context, int level) {
    final c = context.colors;
    final media = MediaQuery.of(context);
    final margin = pageMargin(context);
    final cards = level == 0;
    return [
      SizedBox(height: media.padding.top),
      const AuthGap(min: 16, max: 36, weight: 20),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(left: margin),
            child: _LockupProbe(
              lockup: _intro?.lockup,
              child: Opacity(
                opacity: _intro?.markHidden ?? false ? 0 : 1,
                child: CuadraMark(entrance: _managed ? null : _enter, entranceMillis: _millis),
              ),
            ),
          ),
          // Con texto muy grande las tarjetas se encogen para no quitarle sitio al logo.
          if (cards)
            Expanded(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  // El pie de 15 dp deja sitio a la rotación y al vaivén de las tarjetas.
                  padding: const EdgeInsets.only(right: 24, bottom: 15),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topRight,
                    child: AuthFloatingCards(entrance: _entrance, entranceMillis: _millis, index: 1),
                  ),
                ),
              ),
            ),
        ],
      ),
      AuthGap(min: cards ? 16 : 40, max: cards ? 40 : 100, weight: cards ? 24 : 60),
      _inset(
        margin,
        _rise(
          2,
          Semantics(
            header: true,
            label: 'Tus cuentas, claras.',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [_headline('Tus cuentas,', c.ink, level >= 1 ? 34 : 44), _headline('claras.', c.accent, level >= 1 ? 34 : 44)],
            ),
          ),
        ),
      ),
      if (level < 2) ...[
        const SizedBox(height: 14),
        _inset(
          margin,
          _rise(
            3,
            Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 290),
                child: Text(
                  'Entra para ver tu saldo, tus gastos y tus espacios compartidos.',
                  style: TextStyle(fontSize: 15, height: 1.45, color: c.muted),
                ),
              ),
            ),
          ),
        ),
      ],
      const AuthGap(min: 16, max: 32, weight: 16),
      _inset(
        20,
        _rise(
          4,
          AuthField(
            controller: _email,
            label: 'Correo electrónico',
            hint: 'tu@correo.com',
            icon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            error: _errors['email'],
          ),
        ),
      ),
      const AuthGap(min: 8, max: 12, weight: 4),
      _inset(
        20,
        _rise(
          5,
          AuthField(
            controller: _password,
            label: 'Contraseña',
            icon: Icons.lock_outline,
            obscure: !_showPassword,
            autofillHints: const [AutofillHints.password],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            error: _errors['password'],
            suffix: PasswordEye(visible: _showPassword, onPressed: () => setState(() => _showPassword = !_showPassword)),
          ),
        ),
      ),
      // El botón del enlace ya deja unos 13 dp sobre el texto: pegado al campo queda a la separación del resto del formulario.
      _inset(
        20,
        _rise(
          6,
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _forgot,
              style: TextButton.styleFrom(minimumSize: const Size(44, 44), padding: const EdgeInsets.symmetric(horizontal: 4)),
              child: Text(
                '¿Olvidaste la contraseña?',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.accent),
              ),
            ),
          ),
        ),
      ),
      if (_formError != null) _inset(20, Padding(padding: const EdgeInsets.only(bottom: 8), child: ErrorBanner(_formError!))),
      const AuthGap(min: 0, max: 4, weight: 2),
      _inset(20, _rise(7, AuthPrimaryButton(label: 'Entrar', onPressed: _submit, loading: _loading))),
      const AuthGap(min: 8, max: 12, weight: 4),
      _inset(
        20,
        _rise(
          8,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              const AuthDivider(),
              GoogleButton(
                height: level >= 1 ? 48 : 56,
                label: 'Continuar con Google',
                onPressed: _loading ? null : () => _run(ref.read(authActionsProvider).signInWithGoogle),
              ),
            ],
          ),
        ),
      ),
      // Recoge lo que sobra tras llenar los demás huecos: el pie queda siempre abajo.
      const AuthGap(min: 8),
      _inset(20, _rise(9, AuthFooterLink(text: '¿No tienes cuenta? ', action: 'Crear cuenta', onPressed: () => context.push('/signup')))),
      SizedBox(height: (media.viewInsets.bottom > 0 ? 0 : media.viewPadding.bottom) + 12),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          AuthBackdrop(reveal: _managed ? _intro!.backdrop : null),
          Positioned.fill(child: AuthFit(maxLevel: 2, builder: _content)),
        ],
      ),
    );
  }
}

// Mide dónde queda el logo en pantalla y se lo comunica a la intro, para que el logo que viaja aterrice exactamente ahí.
class _LockupProbe extends StatefulWidget {
  const _LockupProbe({required this.lockup, required this.child});

  final ValueNotifier<Offset?>? lockup;
  final Widget child;

  @override
  State<_LockupProbe> createState() => _LockupProbeState();
}

class _LockupProbeState extends State<_LockupProbe> {
  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = widget.lockup;
      final box = context.findRenderObject();
      if (!mounted || notifier == null || box is! RenderBox || !box.attached) return;
      final position = box.localToGlobal(Offset.zero);
      if (notifier.value == null || (notifier.value! - position).distance > 0.5) notifier.value = position;
    });
    return widget.child;
  }
}

// Cada línea del titular se encoge para caber en pantallas estrechas en lugar de partirse.
Widget _headline(String text, Color color, double size) => FittedBox(
  fit: BoxFit.scaleDown,
  alignment: Alignment.centerLeft,
  child: Text(
    text,
    style: displayStyle(size, weight: FontWeight.w600, color: color, height: 1.02).copyWith(letterSpacing: -1.5),
  ),
);
