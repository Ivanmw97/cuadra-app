import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/banks.dart';
import '../../core/errors.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/brand_logo.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/widgets.dart';
import '../../domain/logic/accounts.dart';
import '../../domain/models/movement.dart';
import '../../providers/actions.dart';
import '../../providers/auth_actions.dart';
import '../../providers/providers.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _steps = 3;

  int _step = 0;
  bool _saving = false;

  final _alias = TextEditingController();
  final _accountName = TextEditingController();
  final _balance = TextEditingController();
  final _bankOther = TextEditingController();
  String _bankChoice = '';
  final _removed = <String>{};
  String? _error;
  bool _loaded = false;

  @override
  void dispose() {
    _alias.dispose();
    _accountName.dispose();
    _balance.dispose();
    _bankOther.dispose();
    super.dispose();
  }

  void _loadDefaults() {
    if (_loaded) return;
    _loaded = true;
    final profile = ref.read(profileProvider).value;
    _alias.text = profile?.alias ?? profile?.firstName ?? '';
    final main = mainAccount(ref.read(accountsProvider).items);
    _accountName.text = main?.name ?? 'Cuenta principal';
  }

  Future<void> _finish({required bool skipped}) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      if (!skipped) {
        final accounts = ref.read(accountsProvider).items;
        final main = mainAccount(accounts);
        final cents = _balance.text.trim().isEmpty ? 0 : parseSignedMoney(_balance.text);
        if (main != null && cents != null) {
          final bank = resolveBank(choice: _bankChoice, other: _bankOther.text);
          await ref
              .read(accountActionsProvider)
              .update(
                main.copyWith(
                  name: _accountName.text.trim().isEmpty ? main.name : _accountName.text.trim(),
                  bank: () => bank,
                  initialCents: cents,
                  initialSet: true,
                ),
              );
        }
        final categoryActions = ref.read(categoryActionsProvider);
        for (final id in _removed) {
          await categoryActions.remove(id);
        }
      }
      await ref.read(authActionsProvider).saveProfile({
        if (!skipped && _alias.text.trim().isNotEmpty) 'alias': _alias.text.trim(),
        'onboarded': true,
      });
      ref.read(onboardingDismissedProvider.notifier).dismiss();
    } catch (error) {
      showToast(messenger, errorMessage(error));
      if (mounted) setState(() => _saving = false);
    }
  }

  void _next() {
    if (_step == 1 && _balance.text.trim().isNotEmpty && parseSignedMoney(_balance.text) == null) {
      setState(() => _error = 'Escribe un importe válido.');
      return;
    }
    setState(() => _error = null);
    if (_step == _steps - 1) {
      _finish(skipped: false);
    } else {
      setState(() => _step++);
    }
  }

  @override
  Widget build(BuildContext context) {
    _loadDefaults();
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
              child: Row(
                children: [
                  const BrandLogo(size: 28),
                  const SizedBox(width: 10),
                  Text('Cuadra', style: displayStyle(20)),
                  const Spacer(),
                  TextButton(onPressed: _saving ? null : () => _finish(skipped: true), child: const Text('Saltar')),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  for (var i = 0; i < _steps; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(color: i <= _step ? c.accent : c.line, borderRadius: BorderRadius.circular(99)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: switch (_step) {
                  0 => _profileStep(),
                  1 => _accountStep(),
                  _ => _categoriesStep(),
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Row(
                children: [
                  if (_step > 0)
                    AppButton(label: 'Atrás', kind: ButtonKind.ghost, onPressed: _saving ? null : () => setState(() => _step--)),
                  const Spacer(),
                  AppButton(label: _step == _steps - 1 ? 'Empezar' : 'Siguiente', onPressed: _next, loading: _saving),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _title(String title, String text) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: displayStyle(26)),
          const SizedBox(height: 8),
          Text(text, style: TextStyle(color: c.muted, fontSize: 15, height: 1.4)),
        ],
      ),
    );
  }

  Widget _profileStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _title('Te damos la bienvenida', 'Empezamos por lo básico. Cómo quieres que te llamemos.'),
      AppField(controller: _alias, label: 'Tu nombre o alias', hint: 'Ej. Iván', textCapitalization: TextCapitalization.words),
    ],
  );

  Widget _accountStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _title('Tu cuenta principal', 'Aquí se apuntarán tus movimientos por defecto. Podrás añadir más cuentas luego.'),
      AppField(controller: _accountName, label: 'Nombre de la cuenta'),
      const SizedBox(height: 14),
      AppSelect<String>(
        label: 'Banco',
        value: _bankChoice,
        options: [
          const AppOption('', 'Sin banco'),
          for (final bank in banks) AppOption(bank, bank),
          const AppOption(otherBank, 'Otro (escribirlo)'),
        ],
        onChanged: (value) => setState(() => _bankChoice = value),
      ),
      if (_bankChoice == otherBank) ...[const SizedBox(height: 14), AppField(controller: _bankOther, label: '¿Qué banco?')],
      const SizedBox(height: 14),
      AppField(
        controller: _balance,
        label: 'Saldo actual (€)',
        hint: '0,00',
        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
        error: _error,
      ),
    ],
  );

  Widget _categoriesStep() {
    final c = context.colors;
    final categories = ref.watch(categoriesProvider).items;

    Widget group(String title, MovementType type) {
      final list = categories.where((cat) => cat.type == type).toList();
      final keptCount = list.where((cat) => !_removed.contains(cat.id)).length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(title),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final cat in list)
                FilterChip(
                  label: Text(cat.name),
                  selected: !_removed.contains(cat.id),
                  avatar: CategoryDot(cat.color),
                  showCheckmark: false,
                  onSelected: (selected) => setState(() {
                    if (selected) {
                      _removed.remove(cat.id);
                    } else if (keptCount > 1) {
                      _removed.add(cat.id);
                    }
                  }),
                ),
            ],
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(
          'Tus categorías',
          'Quita las que no vayas a usar. Siempre te queda al menos una de cada tipo y podrás crear más en Ajustes.',
        ),
        group('Gastos', MovementType.expense),
        const SizedBox(height: 20),
        group('Ingresos', MovementType.income),
        const SizedBox(height: 16),
        Text('Pulsa una categoría para quitarla o recuperarla.', style: TextStyle(color: c.muted, fontSize: 12)),
      ],
    );
  }
}
