import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/art/avatars.dart';
import '../../core/errors.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/page.dart';
import '../../core/ui/profile_avatar.dart';
import '../../core/ui/widgets.dart';
import '../../providers/auth_actions.dart';
import '../../providers/providers.dart';
import 'password_form.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final TextEditingController _alias;
  late final TextEditingController _first;
  late final TextEditingController _last;
  String? _avatarId;
  int _color = 0;
  bool _saving = false;
  // Valores con los que se abrió la pantalla: Guardar solo se activa si algo cambia.
  late final ({String alias, String first, String last, String? avatar, int color}) _initial;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider).value;
    _alias = TextEditingController(text: profile?.alias ?? '');
    _first = TextEditingController(text: profile?.firstName ?? '');
    _last = TextEditingController(text: profile?.lastName ?? '');
    _avatarId = profile?.avatarId;
    _color = profile?.avatarColor ?? 0;
    _initial = (alias: _alias.text, first: _first.text, last: _last.text, avatar: _avatarId, color: _color);
  }

  bool get _dirty =>
      _alias.text.trim() != _initial.alias.trim() ||
      _first.text.trim() != _initial.first.trim() ||
      _last.text.trim() != _initial.last.trim() ||
      _avatarId != _initial.avatar ||
      (_avatarId == null && _color != _initial.color);

  @override
  void dispose() {
    _alias.dispose();
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  String get _previewName {
    final alias = _alias.text.trim();
    if (alias.isNotEmpty) return alias;
    final full = '${_first.text} ${_last.text}'.trim();
    return full.isEmpty ? ref.read(displayNameProvider) : full;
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
        'avatar_id': _avatarId,
        'avatar_color': _color,
        if (_avatarId != null) 'avatar_photo': null,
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
    final c = context.colors;
    final profile = ref.watch(profileProvider).value;
    final photo = _avatarId == null ? profile?.avatarPhoto : null;

    Widget choice({required bool selected, required Widget child, required String label, required VoidCallback onTap}) => Semantics(
      label: label,
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 60,
          height: 60,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: selected ? c.accent : Colors.transparent, width: 2.5),
          ),
          child: child,
        ),
      ),
    );

    return PageScaffold(
      title: 'Tu perfil',
      bottomBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: AppButton(label: 'Guardar', block: true, onPressed: _dirty ? _save : null, loading: _saving),
        ),
      ),
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ProfileAvatar(name: _previewName, size: 96, colorIndex: _color, photo: photo, avatarId: _avatarId),
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Tu avatar'),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  choice(
                    selected: _avatarId == null,
                    label: 'Iniciales',
                    onTap: () => setState(() => _avatarId = null),
                    child: UserAvatar(name: _previewName, size: 54, colorIndex: _color),
                  ),
                  for (final art in avatarArts)
                    choice(
                      selected: _avatarId == art.id,
                      label: art.name,
                      onTap: () => setState(() => _avatarId = art.id),
                      child: ProfileAvatar(name: _previewName, size: 54, avatarId: art.id),
                    ),
                ],
              ),
              if (_avatarId == null) ...[
                const SizedBox(height: 16),
                const FieldLabel('Color de las iniciales'),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var i = 0; i < 8; i++)
                      GestureDetector(
                        onTap: () => setState(() => _color = i),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: c.category(i),
                            shape: BoxShape.circle,
                            border: Border.all(color: _color == i ? c.ink : Colors.transparent, width: 2.5),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              if (photo != null) ...[
                const SizedBox(height: 12),
                Text('Tienes una foto subida desde la web. Elegir un avatar la sustituye.', style: TextStyle(fontSize: 12, color: c.muted)),
              ],
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppField(
                controller: _alias,
                label: 'Cómo quieres que te llamemos',
                hint: 'Alias',
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),
              AppField(
                controller: _first,
                label: 'Nombre',
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),
              AppField(
                controller: _last,
                label: 'Apellidos',
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
        if (ref.watch(authStateProvider).value?.hasPassword ?? false)
          AppCard(
            onTap: () => showAppSheet<void>(context, title: 'Cambiar contraseña', builder: (_) => const PasswordForm()),
            child: Row(
              children: [
                Icon(Icons.lock_outline, color: c.muted),
                const SizedBox(width: 14),
                const Expanded(
                  child: Text('Cambiar contraseña', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                ),
                Icon(Icons.chevron_right, color: c.muted),
              ],
            ),
          ),
      ],
    );
  }
}
