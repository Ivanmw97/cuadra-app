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
import '../../core/ui/widgets.dart';
import '../../providers/auth_actions.dart';
import 'auth_intro.dart';
import 'auth_intro_policy.dart';
import 'auth_widgets.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> with SingleTickerProviderStateMixin {
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final AnimationController _intro = AnimationController(vsync: this, duration: introLength);
  bool _animateIntro = !AuthIntroPolicy.suppressed;
  // Cambia en cada repetición para que los campos vuelvan a entrar desde cero.
  int _generation = 0;

  bool _showPassword = false;
  bool _loading = false;
  bool _started = false;
  String? _formError;
  final _errors = <String, String>{};

  @override
  void initState() {
    super.initState();
    AuthIntroPolicy.epoch.addListener(_replay);
  }

  // La app vuelve a primer plano: la secuencia se rehace entera desde el fotograma 0, o se pinta el estado final completo; nunca algo intermedio.
  void _replay() {
    if (!mounted) return;
    setState(() {
      _animateIntro = !AuthIntroPolicy.suppressed;
      _generation++;
      if (_animateIntro && !motionOff(context)) {
        _intro
          ..value = 0
          ..forward();
      } else {
        _intro.value = 1;
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (_animateIntro && !motionOff(context)) {
      _intro.forward();
    } else {
      _intro.value = 1;
    }
  }

  @override
  void dispose() {
    AuthIntroPolicy.epoch.removeListener(_replay);
    _intro.dispose();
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

  // Con la secuencia en marcha los campos esperan a que el panel termine de encogerse; sin ella aparecen ya, en su sitio final.
  bool get _playing => _animateIntro && !motionOff(context);

  Duration _delay(double seconds) => _playing ? Duration(milliseconds: (seconds * 1000).round()) : Duration.zero;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final media = MediaQuery.of(context);
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                pageMargin(context),
                360 + (media.padding.top > 24 ? media.padding.top - 24 : 0),
                pageMargin(context),
                sheetBottomMargin(context),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  UpIn(
                    key: ValueKey('3.0-$_generation'),
                    delay: _delay(3.0),
                    immediate: !_playing,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('Bienvenido', style: displayStyle(26, weight: FontWeight.w600)),
                    ),
                  ),
                  UpIn(
                    key: ValueKey('3.08-$_generation'),
                    delay: _delay(3.08),
                    immediate: !_playing,
                    child: AuthField(
                      controller: _email,
                      hint: 'Correo electrónico',
                      icon: Icons.mail_outline,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      error: _errors['email'],
                    ),
                  ),
                  UpIn(
                    key: ValueKey('3.16-$_generation'),
                    delay: _delay(3.16),
                    immediate: !_playing,
                    child: AuthField(
                      controller: _password,
                      hint: 'Contraseña',
                      icon: Icons.lock_outline,
                      obscure: !_showPassword,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      error: _errors['password'],
                      suffix: IconButton(
                        tooltip: _showPassword ? 'Ocultar contraseña' : 'Mostrar contraseña',
                        icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 19, color: c.muted),
                        onPressed: () => setState(() => _showPassword = !_showPassword),
                      ),
                    ),
                  ),
                  UpIn(
                    key: ValueKey('3.2-$_generation'),
                    delay: _delay(3.2),
                    immediate: !_playing,
                    child: Align(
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
                  if (_formError != null) ErrorBanner(_formError!),
                  UpIn(
                    key: ValueKey('3.28-$_generation'),
                    delay: _delay(3.28),
                    immediate: !_playing,
                    child: AppButton(label: 'Entrar', onPressed: _submit, loading: _loading, block: true, height: 56),
                  ),
                  UpIn(
                    key: ValueKey('3.36-$_generation'),
                    delay: _delay(3.36),
                    immediate: !_playing,
                    child: GoogleButton(
                      label: 'Continuar con Google',
                      onPressed: _loading ? null : () => _run(ref.read(authActionsProvider).signInWithGoogle),
                    ),
                  ),
                  UpIn(
                    key: ValueKey('3.44-$_generation'),
                    delay: _delay(3.44),
                    immediate: !_playing,
                    child: Center(
                      child: TextButton(
                        onPressed: () => context.push('/signup'),
                        style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                        child: Text.rich(
                          TextSpan(
                            text: '¿No tienes cuenta? ',
                            style: TextStyle(fontSize: 13, color: c.muted),
                            children: [
                              TextSpan(
                                text: 'Crear cuenta',
                                style: TextStyle(fontWeight: FontWeight.w700, color: c.accent),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              ignoring: _intro.value < 1,
              child: AuthHeader(animation: _intro, height: 330),
            ),
          ),
        ],
      ),
    );
  }
}
