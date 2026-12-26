import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/google_button.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/nav_metrics.dart';
import '../../providers/auth_actions.dart';
import 'auth_decor.dart';
import 'auth_layout.dart';
import 'auth_widgets.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> with SingleTickerProviderStateMixin {
  // Bloques de la entrada: volver y marca, titular, subtítulo, nombre y apellidos, correo, contraseña, términos, botón, separador con Google y pie.
  static const _last = 9;
  static final _millis = entranceMillis(_last);

  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _millis),
  );
  bool _started = false;
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _showPassword = false;
  bool _acceptTerms = false;
  bool _loading = false;
  String? _formError;
  final _errors = <String, String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (motionOff(context)) {
      _enter.value = 1;
    } else {
      _enter.forward();
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool _validate() {
    final errors = <String, String>{};
    if (_firstName.text.trim().isEmpty) errors['firstName'] = 'Escribe tu nombre.';
    if (!emailPattern.hasMatch(_email.text.trim())) errors['email'] = 'Escribe un correo válido.';
    if (_password.text.isEmpty) {
      errors['password'] = 'Escribe tu contraseña.';
    } else if (_password.text.length < 8) {
      errors['password'] = 'Mínimo 8 caracteres.';
    }
    if (!_acceptTerms) errors['terms'] = 'Debes aceptar los términos para crear la cuenta.';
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
    await _run(
      () => ref
          .read(authActionsProvider)
          .signUp(email: _email.text.trim(), password: _password.text, firstName: _firstName.text.trim(), lastName: _lastName.text.trim()),
    );
  }

  Widget _rise(int index, Widget child) => AuthRise(index: index, animation: _enter, totalMillis: _millis, child: child);

  Widget _inset(Widget child) => Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: child);

  List<Widget> _content(BuildContext context, int level) {
    final c = context.colors;
    final media = MediaQuery.of(context);
    final margin = pageMargin(context);
    const itemGap = AuthGap(min: 8, max: 18, weight: 6);
    return [
      // La cabecera queda siempre por debajo de la zona segura superior, con al menos 12 dp.
      SizedBox(height: media.padding.top),
      const AuthGap(min: 12, max: 26, weight: 14),
      _rise(
        0,
        Row(
          children: [
            const SizedBox(width: 16),
            Pressable(
              child: Semantics(
                button: true,
                label: 'Volver',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle, boxShadow: c.shadow),
                    child: Icon(Icons.arrow_back, color: c.ink, size: 22),
                  ),
                ),
              ),
            ),
            const Spacer(),
            CuadraMark(size: 28, wordSize: 18, entrance: _enter, entranceMillis: _millis),
            SizedBox(width: margin),
          ],
        ),
      ),
      const AuthGap(min: 12, max: 68, weight: 24),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: margin),
        child: _rise(
          1,
          Semantics(
            header: true,
            label: 'Crea tu cuenta.',
            excludeSemantics: true,
            child: level >= 3
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text.rich(
                      TextSpan(
                        text: 'Crea tu ',
                        children: [
                          TextSpan(
                            text: 'cuenta.',
                            style: TextStyle(color: c.accent),
                          ),
                        ],
                      ),
                      style: displayStyle(30, weight: FontWeight.w600, color: c.ink, height: 1.02).copyWith(letterSpacing: -1.5),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [_headline('Crea tu', c.ink), _headline('cuenta.', c.accent)],
                  ),
          ),
        ),
      ),
      if (level < 2) ...[
        const SizedBox(height: 12),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: margin),
          child: _rise(
            2,
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Tarda menos de un minuto.', style: TextStyle(fontSize: 15, height: 1.45, color: c.muted)),
            ),
          ),
        ),
      ],
      const AuthGap(min: 16, max: 44, weight: 16),
      _inset(
        _rise(
          3,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: AuthField(
                  controller: _firstName,
                  label: 'Nombre',
                  hint: 'Tu nombre',
                  icon: Icons.person_outline,
                  error: _errors['firstName'],
                  autofillHints: const [AutofillHints.givenName],
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                ),
              ),
              Expanded(
                child: AuthField(
                  controller: _lastName,
                  label: 'Apellidos',
                  hint: 'Tus apellidos',
                  autofillHints: const [AutofillHints.familyName],
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                ),
              ),
            ],
          ),
        ),
      ),
      itemGap,
      _inset(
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
      itemGap,
      _inset(
        _rise(
          5,
          AuthField(
            controller: _password,
            label: 'Contraseña',
            hint: 'Mínimo 8 caracteres',
            icon: Icons.lock_outline,
            obscure: !_showPassword,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            error: _errors['password'],
            suffix: PasswordEye(visible: _showPassword, onPressed: () => setState(() => _showPassword = !_showPassword)),
          ),
        ),
      ),
      itemGap,
      _inset(
        _rise(
          6,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TermsCheck(value: _acceptTerms, onChanged: (value) => setState(() => _acceptTerms = value)),
              if (_errors['terms'] != null) Text(_errors['terms']!, style: TextStyle(fontSize: 12, color: c.neg)),
            ],
          ),
        ),
      ),
      if (_formError != null) _inset(Padding(padding: const EdgeInsets.only(bottom: 8), child: ErrorBanner(_formError!))),
      itemGap,
      _inset(_rise(7, AuthPrimaryButton(label: 'Crear cuenta', onPressed: _submit, loading: _loading))),
      itemGap,
      _inset(
        _rise(
          8,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              const AuthDivider(),
              GoogleButton(
                height: level >= 1 ? 48 : 56,
                label: 'Registrarse con Google',
                onPressed: _loading ? null : () => _run(ref.read(authActionsProvider).signInWithGoogle),
              ),
            ],
          ),
        ),
      ),
      // Recoge lo que sobra tras llenar los demás huecos: el pie queda siempre abajo.
      const AuthGap(min: 8),
      _inset(_rise(9, AuthFooterLink(text: '¿Ya tienes cuenta? ', action: 'Entrar', onPressed: () => Navigator.of(context).pop()))),
      SizedBox(height: (media.viewInsets.bottom > 0 ? 0 : media.viewPadding.bottom) + 12),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          const AuthBackdrop(size: 200, offset: -110),
          Positioned.fill(child: AuthFit(maxLevel: 3, builder: _content)),
        ],
      ),
    );
  }
}

class _TermsCheck extends StatelessWidget {
  const _TermsCheck({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bold = TextStyle(fontWeight: FontWeight.w600, color: c.accent);
    return Semantics(
      checked: value,
      label: 'Acepto los términos y la privacidad',
      excludeSemantics: true,
      onTap: () => onChanged(!value),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              AnimatedContainer(
                duration: motionOff(context) ? Duration.zero : const Duration(milliseconds: 150),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: value ? c.accent : c.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: value ? c.accent : c.line, width: 1.5),
                ),
                child: value ? Icon(Icons.check_rounded, size: 17, color: c.onAccent) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: 'Acepto los ',
                    style: TextStyle(fontSize: 13, color: c.muted),
                    children: [
                      TextSpan(text: 'términos', style: bold),
                      const TextSpan(text: ' y la '),
                      TextSpan(text: 'privacidad', style: bold),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Cada línea del titular se encoge para caber en pantallas estrechas en lugar de partirse.
Widget _headline(String text, Color color) => FittedBox(
  fit: BoxFit.scaleDown,
  alignment: Alignment.centerLeft,
  child: Text(
    text,
    style: displayStyle(38, weight: FontWeight.w600, color: color, height: 1.02).copyWith(letterSpacing: -1.5),
  ),
);
