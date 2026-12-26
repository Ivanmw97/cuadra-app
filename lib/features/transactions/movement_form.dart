import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/icons.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/widgets.dart';
import '../../domain/models/movement.dart';
import '../../providers/actions.dart';
import '../../providers/providers.dart';
import '../shell/new_movement_sheet.dart';
import '../../providers/highlight.dart';

// Nuevo y edición comparten la misma hoja, a pantalla casi completa.
Future<void> showMovementForm(BuildContext context, {Movement? editing, MovementType initialType = MovementType.expense}) {
  return showMovementSheet(context, editing: editing, initialType: initialType);
}

class MovementForm extends ConsumerStatefulWidget {
  const MovementForm({
    super.key,
    this.editing,
    this.initialType = MovementType.expense,
    this.onDone,
    this.fillHeight = false,
    this.expandKeypad = true,
    this.bottomReserve = 12,
  });

  final Movement? editing;
  final MovementType initialType;
  // Si se da, cierra la hoja del shell en vez de hacer pop de la ruta.
  final VoidCallback? onDone;
  // Ocupa todo el alto disponible (hoja del shell) en vez de crecer con su contenido.
  final bool fillHeight;
  // El teclado numérico reparte el alto que sobra (alta); si no, tiene su tamaño y el cuerpo se desplaza (edición).
  final bool expandKeypad;
  // Hueco inferior bajo Guardar, para la X del botón +.
  final double bottomReserve;

  @override
  ConsumerState<MovementForm> createState() => _MovementFormState();
}

class _MovementFormState extends ConsumerState<MovementForm> with WidgetsBindingObserver {
  final _amount = TextEditingController();
  final _description = TextEditingController();
  final _descriptionFocus = FocusNode();

  // `null` es el traspaso, que solo existe al crear.
  late MovementType? _type = widget.editing?.type ?? widget.initialType;
  String? _transferFrom;
  String? _transferTo;
  late String _date = widget.editing?.date ?? today();
  String? _categoryId;
  String? _accountId;
  bool _saving = false;
  bool _confirmingDelete = false;
  final _errors = <String, String>{};
  // El teclado numérico propio se aparta mientras se escribe en el campo de descripción.
  bool _typing = false;

  Movement? get _editing => widget.editing;

  void _close(NavigatorState navigator) => widget.onDone != null ? widget.onDone!() : navigator.pop();

  @override
  void initState() {
    super.initState();
    _descriptionFocus.addListener(_onFocusChange);
    WidgetsBinding.instance.addObserver(this);
    final editing = _editing;
    if (editing != null) {
      _amount.text = moneyInput(editing.amountCents);
      _description.text = editing.description;
      _categoryId = editing.categoryId;
      _accountId = editing.accountId;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _descriptionFocus.removeListener(_onFocusChange);
    _descriptionFocus.dispose();
    super.dispose();
  }

  // Al minimizar el teclado del sistema el campo conserva el foco y la zona del teclado numérico quedaría vacía. Se quita el foco solo cuando
  // el teclado llegó a verse y vuelve a 0, para no reaccionar a un 0 transitorio al abrir la hoja, al girar o mientras sube.
  bool _keyboardSeen = false;

  @override
  void didChangeMetrics() {
    final view = View.maybeOf(context);
    if (view == null) return;
    final bottom = view.viewInsets.bottom / view.devicePixelRatio;
    if (bottom > 100) {
      _keyboardSeen = true;
    } else if (bottom == 0 && _keyboardSeen) {
      _keyboardSeen = false;
      if (_descriptionFocus.hasFocus) _descriptionFocus.unfocus();
    }
  }

  void _onFocusChange() {
    if (_typing != _descriptionFocus.hasFocus) setState(() => _typing = _descriptionFocus.hasFocus);
  }

  String? _resolvedAccount() {
    final accounts = ref.read(accountsProvider).items;
    bool valid(String? id) => id != null && accounts.any((a) => a.id == id && !a.archived);
    if (valid(_accountId)) return _accountId;
    final last = ref.read(lastAccountProvider);
    if (valid(last)) return last;
    return ref.read(mainAccountIdProvider);
  }

  Future<void> _submit() async {
    final cents = parseMoney(_amount.text);
    final categories = ref.read(categoriesProvider).items.where((c) => c.type == _type).toList();
    final categoryId = categories.any((c) => c.id == _categoryId) ? _categoryId : categories.firstOrNull?.id;

    final errors = <String, String>{};
    if (cents == null || cents <= 0) errors['amount'] = 'Escribe un importe mayor que 0.';
    if (_description.text.trim().isEmpty) errors['description'] = 'Añade una descripción.';
    if (categoryId == null) errors['category'] = 'Crea una categoría en Ajustes primero.';
    setState(
      () => _errors
        ..clear()
        ..addAll(errors),
    );
    if (errors.isNotEmpty || cents == null || categoryId == null) {
      if (errors.containsKey('description')) _descriptionFocus.requestFocus();
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final main = ref.read(mainAccountIdProvider);
    final selected = _resolvedAccount();
    // Solo se guarda la cuenta cuando no es la principal, para no marcar movimientos que ya caen ahí por defecto.
    final accountId = selected != null && selected != main ? selected : null;
    final actions = ref.read(movementActionsProvider);

    setState(() => _saving = true);
    try {
      final editing = _editing;
      Movement? created;
      if (editing == null) {
        created = await actions.add(
          Movement(
            id: '',
            type: _type!,
            description: _description.text.trim(),
            categoryId: categoryId,
            amountCents: cents,
            date: _date,
            accountId: accountId,
          ),
        );
      } else {
        await actions.update(
          editing.copyWith(
            type: _type!,
            description: _description.text.trim(),
            categoryId: categoryId,
            amountCents: cents,
            date: _date,
            accountId: editing.cardId != null ? () => editing.accountId : () => accountId,
          ),
        );
      }
      if (selected != null) await ref.read(lastAccountProvider.notifier).remember(selected);
      if (created != null) {
        ref.read(highlightedMovementProvider.notifier).highlight(created.id);
        final name = categories.where((c) => c.id == categoryId).firstOrNull?.name;
        showToast(
          messenger,
          '${_type == MovementType.income ? 'Ingreso' : 'Gasto'} de ${formatMoney(cents)}${name == null ? '' : ' en $name'}',
          duration: const Duration(seconds: 2),
        );
      } else {
        showToast(messenger, 'Movimiento guardado', duration: const Duration(seconds: 2));
      }
      _close(navigator);
    } catch (error) {
      if (mounted) setState(() => _errors['save'] = errorMessage(error));
    }
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _delete() async {
    final editing = _editing;
    if (editing == null) return;
    if (!_confirmingDelete) {
      setState(() => _confirmingDelete = true);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final actions = ref.read(movementActionsProvider);
    final removed = await actions.remove(editing.id);
    showToast(
      messenger,
      'Movimiento borrado',
      actionLabel: actions.canRestore(removed) ? 'Deshacer' : null,
      onAction: actions.canRestore(removed) ? () => actions.restore(removed) : null,
    );
    _close(navigator);
  }

  void _key(String key) {
    final text = _amount.text;
    final comma = text.indexOf(',');
    if (key == '⌫') {
      if (text.isNotEmpty) _amount.text = text.substring(0, text.length - 1);
    } else if (key == ',') {
      if (comma < 0) _amount.text = text.isEmpty ? '0,' : '$text,';
    } else if (comma >= 0 ? text.length - comma <= 2 : text.length < 9) {
      _amount.text = text == '0' ? key : '$text$key';
    }
    setState(() => _errors.remove('amount'));
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: fromDateKey(_date),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = toDateKey(picked));
  }

  Future<void> _submitTransfer() async {
    final cents = parseMoney(_amount.text);
    final accounts = ref.read(accountsProvider).items.where((a) => !a.archived).toList();
    final from = accounts.where((a) => a.id == (_transferFrom ?? _resolvedAccount())).firstOrNull;
    final to = accounts.where((a) => a.id == _transferTo).firstOrNull ?? accounts.where((a) => a.id != from?.id).firstOrNull;
    final errors = <String, String>{};
    if (cents == null || cents <= 0) errors['amount'] = 'Escribe un importe mayor que 0.';
    if (from == null || to == null || from.id == to.id) errors['transfer'] = 'Elige dos cuentas distintas.';
    setState(
      () => _errors
        ..clear()
        ..addAll(errors),
    );
    if (errors.isNotEmpty || cents == null || from == null || to == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      final done = await ref.read(accountActionsProvider).transfer(from: from, to: to, cents: cents, date: _date);
      if (done) {
        showToast(messenger, 'Traspaso de ${formatMoney(cents)}', duration: const Duration(seconds: 2));
        _close(navigator);
      } else {
        setState(() => _errors['save'] = 'No se pudo hacer el traspaso.');
      }
    } catch (error) {
      if (mounted) setState(() => _errors['save'] = errorMessage(error));
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final editing = _editing;
    final linked = editing?.isLinked ?? false;
    final isTransfer = _type == null;
    final type = _type ?? MovementType.expense;
    final categories = ref.watch(categoriesProvider).items.where((cat) => cat.type == type).toList();
    final category = categories.where((cat) => cat.id == _categoryId).firstOrNull ?? categories.firstOrNull;
    final accounts = ref.watch(accountsProvider).items;
    final selectable = accounts.where((a) => !a.archived || a.id == _accountId).toList();
    final showAccount = selectable.length > 1 && editing?.cardId == null && !linked;
    final account = selectable.where((a) => a.id == _resolvedAccount()).firstOrNull;
    final active = accounts.where((a) => !a.archived).toList();
    final transferFrom = active.where((a) => a.id == (_transferFrom ?? _resolvedAccount())).firstOrNull ?? active.firstOrNull;
    final transferTo =
        active.where((a) => a.id == _transferTo && a.id != transferFrom?.id).firstOrNull ??
        active.where((a) => a.id != transferFrom?.id).firstOrNull;

    String? note;
    if (editing?.transferId != null) {
      note =
          'Este movimiento es un traspaso y existe en dos cuentas. Para cambiarlo, bórralo y créalo de nuevo; se borran los dos a la vez.';
    } else if (editing?.loanOf != null) {
      note = 'Este movimiento es el dinero de un préstamo al entrar en tu cuenta. Para cambiarlo, bórralo y créalo de nuevo.';
    } else if (editing?.spaceId != null) {
      note = editing?.spaceExpenseId != null
          ? 'Este gasto es de un espacio compartido. Para cambiarlo, edítalo desde la web; aquí se actualiza solo. Si lo borras, solo se quita de tu cuenta.'
          : 'Este movimiento viene de saldar un espacio compartido. Para cambiarlo, bórralo y créalo de nuevo.';
    }

    final shortScreen = widget.fillHeight && MediaQuery.sizeOf(context).height < 720;
    final amountText = _amount.text.isEmpty ? '0' : _amount.text;
    final saveLabel = editing != null
        ? 'Guardar cambios'
        : isTransfer
        ? 'Guardar traspaso'
        : type == MovementType.income
        ? 'Guardar ingreso'
        : 'Guardar gasto';

    final upper = <Widget>[
      if (note != null)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: c.hover, borderRadius: BorderRadius.circular(12)),
          child: Text(note, style: TextStyle(color: c.muted, fontSize: 14)),
        )
      else ...[
        _TypePill(
          height: shortScreen ? 40 : 44,
          value: _type,
          options: [
            (MovementType.expense, 'Gasto'),
            (MovementType.income, 'Ingreso'),
            if (editing == null && active.length > 1) (null, 'Traspaso'),
          ],
          onChanged: (value) => setState(() => _type = value),
        ),
        SizedBox(height: shortScreen ? 6 : 18),
        // Tocar el importe devuelve el foco al teclado numérico: se quita el de la descripción, que cierra el teclado del sistema.
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _descriptionFocus.unfocus(),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$amountText €',
                style: displayStyle(
                  shortScreen ? 34 : 56,
                  weight: FontWeight.w600,
                  color: _amount.text.isEmpty ? c.muted : c.ink,
                ).copyWith(letterSpacing: -2),
              ),
            ),
          ),
        ),
        if (_errors['amount'] != null)
          Center(
            child: Text(_errors['amount']!, style: TextStyle(fontSize: 12.5, color: c.neg)),
          ),
        if (!isTransfer) ...[
          SizedBox(height: shortScreen ? 6 : 10),
          AppField(
            controller: _description,
            focusNode: _descriptionFocus,
            label: 'Descripción',
            hint: 'Ej. Compra semanal',
            error: _errors['description'],
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
          ),
        ],
        SizedBox(height: shortScreen ? 6 : 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (isTransfer) ...[
                _Chip(
                  icon: Icons.north_east,
                  label: 'De ${transferFrom?.name ?? '—'}',
                  highlight: true,
                  onTap: () async {
                    final id = await showOptionsPicker<String>(
                      context,
                      title: 'Traspasar desde',
                      value: transferFrom?.id,
                      options: [for (final a in active) AppOption(a.id, a.name)],
                    );
                    if (id != null) setState(() => _transferFrom = id);
                  },
                ),
                _Chip(
                  icon: Icons.south_east,
                  label: 'A ${transferTo?.name ?? '—'}',
                  onTap: () async {
                    final id = await showOptionsPicker<String>(
                      context,
                      title: 'Traspasar a',
                      value: transferTo?.id,
                      options: [for (final a in active.where((a) => a.id != transferFrom?.id)) AppOption(a.id, a.name)],
                    );
                    if (id != null) setState(() => _transferTo = id);
                  },
                ),
              ] else ...[
                if (category != null)
                  _Chip(
                    icon: iconData(category.icon),
                    label: category.name,
                    highlight: true,
                    onTap: () async {
                      final id = await showOptionsPicker<String>(
                        context,
                        title: 'Categoría',
                        value: category.id,
                        options: [for (final cat in categories) AppOption(cat.id, cat.name)],
                      );
                      if (id != null) setState(() => _categoryId = id);
                    },
                  ),
                if (showAccount && account != null)
                  _Chip(
                    icon: Icons.account_balance_wallet_outlined,
                    label: account.name,
                    onTap: () async {
                      final id = await showOptionsPicker<String>(
                        context,
                        title: type == MovementType.income ? 'Ingresar en' : 'Pagar desde',
                        value: account.id,
                        options: [for (final a in selectable) AppOption(a.id, a.name)],
                      );
                      if (id != null) setState(() => _accountId = id);
                    },
                  ),
              ],
              _Chip(label: _date == today() ? 'Hoy' : shortDate(_date), onTap: _pickDate),
            ],
          ),
        ),
        if (_errors['category'] != null)
          Center(
            child: Text(_errors['category']!, style: TextStyle(fontSize: 12.5, color: c.neg)),
          ),
        if (_errors['transfer'] != null)
          Center(
            child: Text(_errors['transfer']!, style: TextStyle(fontSize: 12.5, color: c.neg)),
          ),
      ],
    ];
    final footer = <Widget>[
      if (_errors['save'] != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            _errors['save']!,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: c.neg),
          ),
        ),
      if (!linked)
        AppButton(
          label: saveLabel,
          icon: Icons.check_rounded,
          height: shortScreen ? 48 : 56,
          block: true,
          loading: _saving,
          onPressed: isTransfer ? _submitTransfer : _submit,
        ),
      if (editing != null) ...[
        const SizedBox(height: 8),
        Row(
          children: [
            AppButton(
              label: _confirmingDelete ? 'Confirmar borrado' : 'Borrar',
              kind: ButtonKind.danger,
              icon: Icons.delete_outline,
              onPressed: _delete,
            ),
            const Spacer(),
            AppButton(label: 'Cancelar', kind: ButtonKind.ghost, onPressed: () => _close(Navigator.of(context))),
          ],
        ),
      ],
    ];
    final hasKeypad = note == null;

    if (!widget.fillHeight) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...upper,
          if (hasKeypad) ...[const SizedBox(height: 10), _Keypad(onKey: _key)],
          const SizedBox(height: 16),
          ...footer,
        ],
      );
    }

    // El árbol es el mismo con el teclado abierto y cerrado: si el campo de descripción cambiara de padre al aparecer el teclado, Flutter lo
    // recrearía, perdería el foco y el sistema cerraría el teclado al instante. Solo cambia el contenido de la zona del teclado numérico.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final footerPadding = EdgeInsets.only(top: shortScreen ? 8 : 12, bottom: keyboardOpen ? 12 : widget.bottomReserve);
    // Cuerpo y teclado numérico se desplazan solo si no caben; Guardar queda fijo abajo.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final gap = box.maxHeight < 500 ? 6.0 : 10.0;
              final Widget keypadArea = !hasKeypad || _typing
                  ? const SizedBox.shrink(key: ValueKey('keypad-hidden'))
                  : Padding(
                      key: const ValueKey('keypad'),
                      padding: EdgeInsets.only(top: gap),
                      child: widget.expandKeypad
                          ? _Keypad(onKey: _key, expand: true, gap: gap)
                          : Align(
                              alignment: Alignment.topCenter,
                              child: _Keypad(onKey: _key, gap: gap),
                            ),
                    );
              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: upper),
                  ),
                  SliverFillRemaining(hasScrollBody: false, child: keypadArea),
                ],
              );
            },
          ),
        ),
        Padding(
          padding: footerPadding,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: footer),
        ),
      ],
    );
  }
}

// Selector Gasto / Ingreso / Traspaso del lienzo; `null` es el traspaso.
class _TypePill extends StatelessWidget {
  const _TypePill({required this.value, required this.options, required this.onChanged, this.height = 44});

  final double height;
  final MovementType? value;
  final List<(MovementType?, String)> options;
  final ValueChanged<MovementType?> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(22)),
      child: Row(
        children: [
          for (final (option, label) in options)
            Expanded(
              child: Pressable(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(option),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: option == value ? c.ink : Colors.transparent, borderRadius: BorderRadius.circular(18)),
                    child: Text(
                      label,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: option == value ? c.bg : c.muted),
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

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.onTap, this.icon, this.highlight = false});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Center(
            child: Container(
              height: 36,
              constraints: const BoxConstraints(maxWidth: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: highlight ? c.accentSoft : c.bg, borderRadius: BorderRadius.circular(18)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[Icon(icon, size: 16, color: highlight ? c.accent : c.ink), const SizedBox(width: 6)],
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: highlight ? c.accent : c.ink),
                    ),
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

class _Keypad extends StatelessWidget {
  const _Keypad({required this.onKey, this.expand = false, this.gap = 10});

  final ValueChanged<String> onKey;
  // Con `expand` las filas se reparten el alto que haya, hasta 56 px por tecla.
  final bool expand;
  final double gap;

  static const _keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', ',', '0', '⌫'];

  Widget _key(BuildContext context, String key) {
    final c = context.colors;
    return Pressable(
      child: Semantics(
        button: true,
        label: key == '⌫'
            ? 'Borrar'
            : key == ','
            ? 'Coma'
            : key,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onKey(key),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(18)),
            child: key == '⌫'
                ? Icon(Icons.backspace_outlined, size: 22, color: c.ink)
                : Text(key, style: displayStyle(22, weight: FontWeight.w500)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Sin LayoutBuilder ni GridView: la zona del teclado vive en un sliver que mide con medidas intrínsecas, que ellos no admiten.
    Widget rows({required bool tall}) => Column(
      mainAxisSize: tall ? MainAxisSize.max : MainAxisSize.min,
      children: [
        for (var row = 0; row < 4; row++) ...[
          if (row > 0) SizedBox(height: gap),
          () {
            final cells = Row(
              children: [
                for (var col = 0; col < 3; col++) ...[
                  if (col > 0) SizedBox(width: gap),
                  Expanded(
                    child: tall
                        ? _key(context, _keys[row * 3 + col])
                        : AspectRatio(aspectRatio: 2.4, child: _key(context, _keys[row * 3 + col])),
                  ),
                ],
              ],
            );
            return tall ? Expanded(child: cells) : cells;
          }(),
        ],
      ],
    );
    if (!expand) return rows(tall: false);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: 4 * 56 + 3 * gap),
        child: rows(tall: true),
      ),
    );
  }
}
