import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/widgets.dart';
import '../../providers/auth_actions.dart';

class PasswordForm extends ConsumerStatefulWidget {
  const PasswordForm({super.key});

  @override
  ConsumerState<PasswordForm> createState() => PasswordFormState();
}

class PasswordFormState extends ConsumerState<PasswordForm> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_current.text.isEmpty || _next.text.length < 6) {
      setState(() => _error = 'La nueva contraseña necesita al menos 6 caracteres.');
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      await ref.read(authActionsProvider).changePassword(_current.text, _next.text);
      showToast(messenger, 'Contraseña cambiada');
      navigator.pop();
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = errorMessage(error);
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppField(controller: _current, label: 'Contraseña actual', obscure: true, autofillHints: const [AutofillHints.password]),
        const SizedBox(height: 14),
        AppField(
          controller: _next,
          label: 'Contraseña nueva',
          obscure: true,
          autofillHints: const [AutofillHints.newPassword],
          error: _error,
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AppButton(label: 'Cancelar', kind: ButtonKind.ghost, onPressed: () => Navigator.of(context).pop()),
            const SizedBox(width: 8),
            AppButton(label: 'Cambiar', onPressed: _save, loading: _saving),
          ],
        ),
      ],
    );
  }
}
