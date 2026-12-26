import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/motion.dart';
import '../../providers/auth_actions.dart';
import 'auth_layout.dart';

final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

// Campo de «A · Claro y sereno»: 62 dp, radio 20, etiqueta pequeña sobre el valor. Con foco, la etiqueta y el icono pasan al acento y el campo
// gana un borde de 1,5 dp y un halo de 4 dp. El borde está siempre (transparente sin foco) para que el campo no cambie de medidas.
class AuthField extends StatefulWidget {
  const AuthField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.icon,
    this.error,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.onSubmitted,
    this.suffix,
    this.fill,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? icon;
  final String? error;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;
  // Color del campo; por defecto la superficie. En una hoja ya blanca se usa el fondo para que se distinga.
  final Color? fill;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final focused = _focus.hasFocus;
    final hasError = widget.error != null;
    final tint = focused ? c.accent : c.muted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _focus.requestFocus,
          child: AnimatedContainer(
            duration: motionOff(context) ? Duration.zero : const Duration(milliseconds: 150),
            constraints: BoxConstraints(minHeight: AuthSizes.field(context)),
            padding: EdgeInsets.only(left: 18, right: widget.suffix == null ? 18 : 6),
            decoration: BoxDecoration(
              color: widget.fill ?? c.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: hasError ? c.neg : (focused ? c.accent : Colors.transparent), width: 1.5),
              boxShadow: [
                ...c.shadow,
                if (focused) BoxShadow(color: c.accentSoft, spreadRadius: 4),
              ],
            ),
            child: Row(
              children: [
                if (widget.icon != null) ...[Icon(widget.icon, size: 19, color: tint), const SizedBox(width: 12)],
                Expanded(
                  child: Semantics(
                    label: widget.label,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ExcludeSemantics(
                          child: Text(
                            widget.label,
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: tint),
                          ),
                        ),
                        TextField(
                          controller: widget.controller,
                          focusNode: _focus,
                          obscureText: widget.obscure,
                          keyboardType: widget.keyboardType,
                          textInputAction: widget.textInputAction,
                          autofillHints: widget.autofillHints,
                          textCapitalization: widget.textCapitalization,
                          onSubmitted: widget.onSubmitted,
                          style: TextStyle(fontSize: 15, color: c.ink),
                          decoration: InputDecoration(
                            hintText: widget.hint,
                            hintStyle: TextStyle(color: c.muted, fontSize: 15),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            isDense: true,
                            contentPadding: const EdgeInsets.only(top: 3, bottom: 2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ?widget.suffix,
              ],
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(left: 18, top: 5),
            child: Text(widget.error!, style: TextStyle(fontSize: 12, color: c.neg)),
          ),
      ],
    );
  }
}

// Entrada escalonada: cada bloque sube 14 dp y aparece en 500 ms, 55 ms después del anterior. Todos leen un mismo controlador, así que repetir la
// secuencia o saltar a su estado final es mover un solo valor.
const riseShift = 14.0;
const riseStep = 55;
const riseMillis = 500;

int entranceMillis(int lastIndex) => lastIndex * riseStep + riseMillis;

class AuthRise extends StatelessWidget {
  const AuthRise({super.key, required this.index, required this.animation, required this.totalMillis, required this.child});

  final int index;
  final Animation<double> animation;
  final int totalMillis;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final off = motionOff(context);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = riseCurve.transform(((animation.value * totalMillis - index * riseStep) / riseMillis).clamp(0.0, 1.0));
        return Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, off ? 0 : riseShift * (1 - t)), child: child),
        );
      },
      child: child,
    );
  }
}

class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({super.key, required this.label, required this.onPressed, this.loading = false});

  final String label;
  final VoidCallback onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Pressable(
      enabled: !loading,
      child: Semantics(
        button: true,
        enabled: !loading,
        label: label,
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(29),
            boxShadow: [
              BoxShadow(
                color: (dark ? Colors.black : const Color(0xFF14201A)).withValues(alpha: dark ? .4 : .22),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Material(
            color: c.ink,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: loading ? null : onPressed,
              child: SizedBox(
                height: AuthSizes.button(context),
                child: Center(
                  child: loading
                      ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: c.bg))
                      : Text(
                          label,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.bg),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AuthDivider extends StatelessWidget {
  const AuthDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Row(
        spacing: 12,
        children: [
          Expanded(child: Divider(color: c.line, thickness: 1, height: 1)),
          Text('o', style: TextStyle(color: c.muted, fontSize: 12)),
          Expanded(child: Divider(color: c.line, thickness: 1, height: 1)),
        ],
      ),
    );
  }
}

// Pie con una frase apagada y una acción en acento.
class AuthFooterLink extends StatelessWidget {
  const AuthFooterLink({super.key, required this.text, required this.action, required this.onPressed});

  final String text;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
        child: Text.rich(
          TextSpan(
            text: text,
            style: TextStyle(fontSize: 14, color: c.muted),
            children: [
              TextSpan(
                text: action,
                style: TextStyle(fontWeight: FontWeight.w600, color: c.accent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Botón del ojo de las contraseñas.
class PasswordEye extends StatelessWidget {
  const PasswordEye({super.key, required this.visible, required this.onPressed});

  final bool visible;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IconButton(
      tooltip: visible ? 'Ocultar contraseña' : 'Mostrar contraseña',
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      icon: Icon(visible ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 19, color: c.muted),
      onPressed: onPressed,
    );
  }
}

class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: c.negSoft, borderRadius: BorderRadius.circular(16)),
      child: Text(message, style: TextStyle(color: c.neg, fontSize: 14)),
    );
  }
}

class ForgotPasswordForm extends ConsumerStatefulWidget {
  const ForgotPasswordForm({super.key, required this.initialEmail});

  final String initialEmail;

  @override
  ConsumerState<ForgotPasswordForm> createState() => _ForgotPasswordFormState();
}

class _ForgotPasswordFormState extends ConsumerState<ForgotPasswordForm> {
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
    if (!emailPattern.hasMatch(email)) {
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
        child: Text(
          'Si existe una cuenta con ese correo, recibirás un enlace para crear una contraseña nueva.',
          style: TextStyle(color: c.accent),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Te enviaremos un enlace para elegir una contraseña nueva.', style: TextStyle(color: c.muted)),
        const SizedBox(height: 14),
        AuthField(
          controller: _email,
          label: 'Correo electrónico',
          icon: Icons.mail_outline,
          fill: c.bg,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          error: _error,
          onSubmitted: (_) => _send(),
        ),
        const SizedBox(height: 16),
        AuthPrimaryButton(label: 'Enviar enlace', onPressed: _send, loading: _loading),
      ],
    );
  }
}
