import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_prefs.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/page.dart';
import '../../core/ui/widgets.dart';
import '../../providers/auth_actions.dart';
import '../../providers/providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final user = ref.watch(authStateProvider).value;
    final name = ref.watch(displayNameProvider);
    final prefs = ref.watch(themePrefsProvider);
    final prefsNotifier = ref.read(themePrefsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          AppCard(
            child: Row(
              children: [
                UserAvatar(name: name, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 17), overflow: TextOverflow.ellipsis),
                      if (user != null) Text(user.email, style: TextStyle(color: c.muted, fontSize: 13), overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                AppButton(label: 'Editar', kind: ButtonKind.secondary, onPressed: () => _editProfile(context)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle('Apariencia'),
                const SizedBox(height: 14),
                Segmented<ThemeMode>(
                  value: prefs.mode,
                  options: const [AppOption(ThemeMode.system, 'Sistema'), AppOption(ThemeMode.light, 'Claro'), AppOption(ThemeMode.dark, 'Oscuro')],
                  onChanged: prefsNotifier.setMode,
                ),
                const SizedBox(height: 18),
                const FieldLabel('Color de acento'),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final accent in AccentId.values)
                      Semantics(
                        label: accent.label,
                        selected: prefs.accent == accent,
                        button: true,
                        child: GestureDetector(
                          onTap: () => prefsNotifier.setAccent(accent),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: accent.swatch,
                              shape: BoxShape.circle,
                              border: Border.all(color: prefs.accent == accent ? c.ink : Colors.transparent, width: 2.5),
                            ),
                            child: prefs.accent == accent ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.category_outlined),
                  title: const Text('Categorías'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/settings/categories'),
                ),
                if (user?.hasPassword ?? false) ...[
                  Divider(height: 1, color: c.line),
                  ListTile(
                    leading: const Icon(Icons.lock_outline),
                    title: const Text('Cambiar contraseña'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => showAppSheet<void>(context, title: 'Cambiar contraseña', builder: (_) => const _PasswordForm()),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppButton(
            label: 'Cerrar sesión',
            kind: ButtonKind.secondary,
            icon: Icons.logout,
            block: true,
            onPressed: () => ref.read(authActionsProvider).signOut(),
          ),
          const SizedBox(height: 20),
          Center(child: Text('Cuadra · versión provisional', style: TextStyle(color: c.muted, fontSize: 12))),
        ],
      ),
    );
  }

  Future<void> _editProfile(BuildContext context) =>
      showAppSheet<void>(context, title: 'Tu perfil', builder: (_) => const _ProfileForm());
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm();

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  late final TextEditingController _alias;
  late final TextEditingController _first;
  late final TextEditingController _last;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider).value;
    _alias = TextEditingController(text: profile?.alias ?? '');
    _first = TextEditingController(text: profile?.firstName ?? '');
    _last = TextEditingController(text: profile?.lastName ?? '');
  }

  @override
  void dispose() {
    _alias.dispose();
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(authActionsProvider).saveProfile({
        'alias': _alias.text.trim(),
        'first_name': _first.text.trim(),
        'last_name': _last.text.trim(),
      });
      showToast(messenger, 'Perfil guardado');
      navigator.pop();
    } catch (error) {
      showToast(messenger, errorMessage(error));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppField(controller: _alias, label: 'Cómo quieres que te llamemos', hint: 'Alias', textCapitalization: TextCapitalization.words),
        const SizedBox(height: 14),
        AppField(controller: _first, label: 'Nombre', textCapitalization: TextCapitalization.words),
        const SizedBox(height: 14),
        AppField(controller: _last, label: 'Apellidos', textCapitalization: TextCapitalization.words),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AppButton(label: 'Cancelar', kind: ButtonKind.ghost, onPressed: () => Navigator.of(context).pop()),
            const SizedBox(width: 8),
            AppButton(label: 'Guardar', onPressed: _save, loading: _saving),
          ],
        ),
      ],
    );
  }
}

class _PasswordForm extends ConsumerStatefulWidget {
  const _PasswordForm();

  @override
  ConsumerState<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends ConsumerState<_PasswordForm> {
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
        AppField(controller: _next, label: 'Contraseña nueva', obscure: true, autofillHints: const [AutofillHints.newPassword], error: _error),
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
