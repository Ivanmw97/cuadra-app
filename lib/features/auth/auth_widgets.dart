import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/widgets.dart';
import '../../providers/auth_actions.dart';

final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

// Campo del lienzo: 56 px, radio 20, blanco con sombra, icono y texto de ayuda dentro.
class AuthField extends StatelessWidget {
  const AuthField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.error,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.onSubmitted,
    this.suffix,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final String? error;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.only(left: 18, right: 6),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: c.shadow,
            border: error == null ? null : Border.all(color: c.neg),
          ),
          child: Row(
            children: [
              Icon(icon, size: 19, color: c.muted),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: controller,
                  obscureText: obscure,
                  keyboardType: keyboardType,
                  textInputAction: textInputAction,
                  autofillHints: autofillHints,
                  textCapitalization: textCapitalization,
                  onSubmitted: onSubmitted,
                  style: const TextStyle(fontSize: 15),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: TextStyle(color: c.muted, fontSize: 15),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 18),
                  ),
                ),
              ),
              ?suffix,
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(left: 18, top: 5),
            child: Text(error!, style: TextStyle(fontSize: 12, color: c.neg)),
          ),
      ],
    );
  }
}

// Entrada escalonada de los campos: suben 28 px y aparecen, con 80 ms de desfase entre ellos.
class UpIn extends StatefulWidget {
  const UpIn({super.key, required this.child, required this.delay, this.immediate = false});

  final Widget child;
  final Duration delay;
  // Se muestra ya en su sitio final, sin entrada.
  final bool immediate;

  @override
  State<UpIn> createState() => _UpInState();
}

class _UpInState extends State<UpIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.immediate) {
      _controller.value = 1;
    } else if (motionOff(context)) {
      _controller.duration = reducedDuration;
      _controller.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final off = motionOff(context);
    final curved = CurvedAnimation(parent: _controller, curve: riseCurve);
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) => Opacity(
        opacity: curved.value.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, off ? 0 : 28 * (1 - curved.value)), child: child),
      ),
      child: widget.child,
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
