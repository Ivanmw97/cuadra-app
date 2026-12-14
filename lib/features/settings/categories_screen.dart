import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/icons.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/page.dart';
import '../../core/ui/widgets.dart';
import '../../domain/models/category.dart';
import '../../domain/models/movement.dart';
import '../../providers/actions.dart';
import '../../providers/providers.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final categories = ref.watch(categoriesProvider).items;
    final expenses = categories.where((cat) => cat.type == MovementType.expense).toList();
    final incomes = categories.where((cat) => cat.type == MovementType.income).toList();

    Widget group(String title, List<Category> list) => AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(padding: const EdgeInsets.fromLTRB(18, 16, 18, 4), child: SectionTitle(title)),
              if (list.isEmpty) Padding(padding: const EdgeInsets.fromLTRB(18, 8, 18, 18), child: Text('Sin categorías.', style: TextStyle(color: c.muted))),
              for (final cat in list)
                ListTile(
                  leading: IconBadge(icon: iconIdFor(cat), color: cat.color, size: 36),
                  title: Text(cat.name),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openForm(context, editing: cat),
                ),
            ],
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Categorías')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Nueva categoría'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [group('Gastos', expenses), const SizedBox(height: 14), group('Ingresos', incomes)],
      ),
    );
  }

  Future<void> _openForm(BuildContext context, {Category? editing}) => showAppSheet<void>(
        context,
        title: editing == null ? 'Nueva categoría' : 'Editar categoría',
        builder: (_) => _CategoryForm(editing: editing),
      );
}

class _CategoryForm extends ConsumerStatefulWidget {
  const _CategoryForm({this.editing});

  final Category? editing;

  @override
  ConsumerState<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends ConsumerState<_CategoryForm> {
  final _name = TextEditingController();
  MovementType _type = MovementType.expense;
  int _color = 0;
  String? _icon;
  String? _error;
  bool _saving = false;
  bool _confirmingDelete = false;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    if (editing != null) {
      _name.text = editing.name;
      _type = editing.type;
      _color = editing.color;
      _icon = iconIdFor(editing);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final categories = ref.read(categoriesProvider).items;
    final editing = widget.editing;
    final String? error = name.isEmpty
        ? 'Escribe un nombre.'
        : categories.any((cat) => cat.id != editing?.id && cat.type == _type && cat.name.toLowerCase() == name.toLowerCase())
            ? 'Ya existe una categoría con ese nombre.'
            : null;
    setState(() => _error = error);
    if (error != null) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final actions = ref.read(categoryActionsProvider);
    setState(() => _saving = true);
    try {
      if (editing == null) {
        await actions.add(Category(id: '', name: name, type: _type, color: _color, icon: _icon));
      } else {
        await actions.update(Category(id: editing.id, name: name, type: editing.type, color: _color, icon: _icon));
      }
      showToast(messenger, editing == null ? 'Categoría creada' : 'Categoría actualizada');
      navigator.pop();
    } catch (error) {
      showToast(messenger, errorMessage(error));
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final editing = widget.editing;
    if (editing == null) return;
    if (!_confirmingDelete) {
      setState(() => _confirmingDelete = true);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(categoryActionsProvider).remove(editing.id);
      showToast(messenger, 'Categoría borrada');
      navigator.pop();
    } catch (error) {
      showToast(messenger, errorMessage(error));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final editing = widget.editing;
    final categories = ref.watch(categoriesProvider).items;
    final movements = ref.watch(movementsProvider).items;
    final sameType = editing == null ? 0 : categories.where((cat) => cat.type == editing.type).length;
    final used = editing != null && movements.any((m) => m.categoryId == editing.id);
    final canDelete = editing != null && sameType > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (editing == null) ...[
          Segmented<MovementType>(
            value: _type,
            options: const [AppOption(MovementType.expense, 'Gasto'), AppOption(MovementType.income, 'Ingreso')],
            onChanged: (type) => setState(() => _type = type),
          ),
          const SizedBox(height: 14),
        ],
        AppField(controller: _name, label: 'Nombre', error: _error, textCapitalization: TextCapitalization.sentences),
        const SizedBox(height: 16),
        const FieldLabel('Color'),
        ColorChoice(value: _color, onChanged: (value) => setState(() => _color = value)),
        const SizedBox(height: 16),
        const FieldLabel('Icono'),
        IconChoice(value: _icon ?? iconFallback, color: _color, onChanged: (value) => setState(() => _icon = value)),
        if (_confirmingDelete && used) ...[
          const SizedBox(height: 14),
          Text('Esta categoría tiene movimientos; se quedarán sin categoría.', style: TextStyle(color: c.muted, fontSize: 13)),
        ],
        const SizedBox(height: 22),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.end,
          children: [
            if (canDelete) AppButton(label: _confirmingDelete ? 'Confirmar borrado' : 'Borrar', kind: ButtonKind.danger, icon: Icons.delete_outline, onPressed: _saving ? null : _delete),
            AppButton(label: 'Cancelar', kind: ButtonKind.ghost, onPressed: () => Navigator.of(context).pop()),
            AppButton(label: 'Guardar', onPressed: _save, loading: _saving),
          ],
        ),
      ],
    );
  }
}
