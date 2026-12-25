import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/google_button.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/nav_metrics.dart';
import '../../core/ui/widgets.dart';
import '../../providers/auth_actions.dart';
import 'auth_widgets.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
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
  void dispose() {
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

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final media = MediaQuery.of(context);
    final top = media.padding.top > 24 ? media.padding.top - 24 : 0.0;
    // Cada bloque entra 80 ms después del anterior.
    var step = 0;
    Duration next() => Duration(milliseconds: 120 + 80 * step++);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(pageMargin(context), 244 + top, pageMargin(context), sheetBottomMargin(context)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  UpIn(
                    delay: next(),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        Expanded(
                          child: AuthField(
                            controller: _firstName,
                            hint: 'Nombre',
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
                            hint: 'Apellidos',
                            icon: Icons.badge_outlined,
                            autofillHints: const [AutofillHints.familyName],
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                          ),
                        ),
                      ],
                    ),
                  ),
                  UpIn(
                    delay: next(),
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
                    delay: next(),
                    child: AuthField(
                      controller: _password,
                      hint: 'Contraseña (mínimo 8 caracteres)',
                      icon: Icons.lock_outline,
                      obscure: !_showPassword,
                      autofillHints: const [AutofillHints.newPassword],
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
                    delay: next(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CheckboxListTile(
                          value: _acceptTerms,
                          onChanged: (value) => setState(() => _acceptTerms = value ?? false),
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(
                            'Acepto los términos de uso y la política de privacidad.',
                            style: TextStyle(fontSize: 14, color: c.muted),
                          ),
                        ),
                        if (_errors['terms'] != null) Text(_errors['terms']!, style: TextStyle(fontSize: 12, color: c.neg)),
                      ],
                    ),
                  ),
                  if (_formError != null) ErrorBanner(_formError!),
                  UpIn(
                    delay: next(),
                    child: AppButton(label: 'Crear cuenta', onPressed: _submit, loading: _loading, block: true, height: 56),
                  ),
                  UpIn(
                    delay: next(),
                    child: Row(
                      spacing: 12,
                      children: [
                        Expanded(child: Divider(color: c.line)),
                        Text('o', style: TextStyle(color: c.muted, fontSize: 12)),
                        Expanded(child: Divider(color: c.line)),
                      ],
                    ),
                  ),
                  UpIn(
                    delay: next(),
                    child: GoogleButton(
                      label: 'Registrarse con Google',
                      onPressed: _loading ? null : () => _run(ref.read(authActionsProvider).signInWithGoogle),
                    ),
                  ),
                  UpIn(
                    delay: next(),
                    child: Center(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                        child: Text.rich(
                          TextSpan(
                            text: '¿Ya tienes cuenta? ',
                            style: TextStyle(fontSize: 13, color: c.muted),
                            children: [
                              TextSpan(
                                text: 'Entrar',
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
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 220 + top,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(44)),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: const Alignment(-0.6, -1),
                    end: const Alignment(0.6, 1),
                    colors: c.heroGradient,
                    stops: const [0, 0.55, 1],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -60,
                      top: -60,
                      child: Container(
                        width: 220,
                        height: 220,
                        decoration: const BoxDecoration(color: Color(0x12FFFFFF), shape: BoxShape.circle),
                      ),
                    ),
                    Positioned(
                      left: 28,
                      right: 20,
                      top: 100 + top,
                      child: UpIn(
                        delay: const Duration(milliseconds: 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Crea tu cuenta',
                              style: displayStyle(32, weight: FontWeight.w600, color: c.onHero).copyWith(letterSpacing: -0.8),
                            ),
                            const SizedBox(height: 8),
                            Text('Tarda menos de un minuto.', style: TextStyle(color: c.onHero, fontSize: 14)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            top: 28 + top,
            child: Pressable(
              child: Semantics(
                button: true,
                label: 'Volver',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(color: Color(0x2EFFFFFF), shape: BoxShape.circle),
                    child: Icon(Icons.arrow_back, color: c.onHero, size: 22),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
