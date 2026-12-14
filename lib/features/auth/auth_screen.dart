import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/brand_logo.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/widgets.dart';
import '../../providers/auth_actions.dart';

enum _Mode { signIn, signUp }

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  _Mode _mode = _Mode.signIn;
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
    final signUp = _mode == _Mode.signUp;
    final errors = <String, String>{};
    if (signUp && _firstName.text.trim().isEmpty) errors['firstName'] = 'Escribe tu nombre.';
    if (!_emailPattern.hasMatch(_email.text.trim())) errors['email'] = 'Escribe un correo válido.';
    if (_password.text.isEmpty) {
      errors['password'] = 'Escribe tu contraseña.';
    } else if (signUp && _password.text.length < 8) {
      errors['password'] = 'Mínimo 8 caracteres.';
    }
    if (signUp && !_acceptTerms) errors['terms'] = 'Debes aceptar los términos para crear la cuenta.';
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
    final auth = ref.read(authActionsProvider);
    final email = _email.text.trim();
    await _run(() => _mode == _Mode.signIn
        ? auth.signIn(email, _password.text)
        : auth.signUp(email: email, password: _password.text, firstName: _firstName.text.trim(), lastName: _lastName.text.trim()));
  }

  Future<void> _forgot() async {
    await showAppSheet<void>(
      context,
      title: 'Recuperar contraseña',
      builder: (context) => _ForgotPassword(initialEmail: _email.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final signIn = _mode == _Mode.signIn;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const BrandLogo(size: 32),
                      const SizedBox(width: 10),
                      Text('Cuadra', style: displayStyle(22)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Segmented<_Mode>(
                    value: _mode,
                    options: const [AppOption(_Mode.signIn, 'Entrar'), AppOption(_Mode.signUp, 'Crear cuenta')],
                    onChanged: (mode) => setState(() {
                      _mode = mode;
                      _errors.clear();
                      _formError = null;
                    }),
                  ),
                  const SizedBox(height: 22),
                  Text(signIn ? 'Bienvenido de nuevo' : 'Crea tu cuenta', style: displayStyle(26)),
                  const SizedBox(height: 6),
                  Text(signIn ? 'Entra para ver tus cuentas.' : 'Te lleva menos de un minuto.', style: TextStyle(color: c.muted)),
                  const SizedBox(height: 20),
                  if (!signIn) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: AppField(
                            controller: _firstName,
                            label: 'Nombre',
                            error: _errors['firstName'],
                            autofillHints: const [AutofillHints.givenName],
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppField(
                            controller: _lastName,
                            label: 'Apellidos',
                            autofillHints: const [AutofillHints.familyName],
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],
                  AppField(
                    controller: _email,
                    label: 'Correo',
                    hint: 'tu@correo.com',
                    icon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    error: _errors['email'],
                  ),
                  const SizedBox(height: 14),
                  AppField(
                    controller: _password,
                    label: 'Contraseña',
                    hint: '••••••••',
                    icon: Icons.lock_outline,
                    obscure: !_showPassword,
                    helper: signIn ? null : 'Mínimo 8 caracteres.',
                    error: _errors['password'],
                    autofillHints: [signIn ? AutofillHints.password : AutofillHints.newPassword],
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    suffix: IconButton(
                      tooltip: _showPassword ? 'Ocultar contraseña' : 'Mostrar contraseña',
                      icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                      onPressed: () => setState(() => _showPassword = !_showPassword),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (signIn)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(onPressed: _forgot, child: const Text('¿Olvidaste la contraseña?')),
                    )
                  else ...[
                    CheckboxListTile(
                      value: _acceptTerms,
                      onChanged: (value) => setState(() => _acceptTerms = value ?? false),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text('Acepto los términos de uso y la política de privacidad.', style: TextStyle(fontSize: 14, color: c.muted)),
                    ),
                    if (_errors['terms'] != null) Text(_errors['terms']!, style: TextStyle(fontSize: 12, color: c.neg)),
                  ],
                  if (_formError != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(color: c.negSoft, borderRadius: BorderRadius.circular(12)),
                      child: Text(_formError!, style: TextStyle(color: c.neg, fontSize: 14)),
                    ),
                  ],
                  const SizedBox(height: 16),
                  AppButton(label: signIn ? 'Entrar' : 'Crear cuenta', onPressed: _submit, loading: _loading, block: true),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: Divider(color: c.line)),
                      Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('o', style: TextStyle(color: c.muted, fontSize: 12))),
                      Expanded(child: Divider(color: c.line)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    label: 'Continuar con Google',
                    kind: ButtonKind.secondary,
                    icon: Icons.g_mobiledata,
                    block: true,
                    onPressed: _loading ? null : () => _run(ref.read(authActionsProvider).signInWithGoogle),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ForgotPassword extends ConsumerStatefulWidget {
  const _ForgotPassword({required this.initialEmail});

  final String initialEmail;

  @override
  ConsumerState<_ForgotPassword> createState() => _ForgotPasswordState();
}

class _ForgotPasswordState extends ConsumerState<_ForgotPassword> {
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _loading = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _email.text.trim();
    if (!_emailPattern.hasMatch(email)) {
      setState(() => _error = 'Escribe un correo válido.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authActionsProvider).sendPasswordReset(email);
      if (mounted) setState(() => _sent = true);
    } catch (error) {
      if (mounted) setState(() => _error = errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (_sent) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(12)),
        child: Text('Si existe una cuenta con ese correo, recibirás un enlace para crear una contraseña nueva.', style: TextStyle(color: c.accent)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Te enviaremos un enlace para elegir una contraseña nueva.', style: TextStyle(color: c.muted)),
        const SizedBox(height: 14),
        AppField(
          controller: _email,
          label: 'Correo electrónico',
          icon: Icons.mail_outline,
          keyboardType: TextInputType.emailAddress,
          error: _error,
          onSubmitted: (_) => _send(),
        ),
        const SizedBox(height: 16),
        AppButton(label: 'Enviar enlace', onPressed: _send, loading: _loading, block: true),
      ],
    );
  }
}
