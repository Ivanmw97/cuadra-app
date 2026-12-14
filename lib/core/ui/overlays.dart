import 'package:flutter/material.dart';

import '../format/dates.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'widgets.dart';

// Hoja inferior a pantalla casi completa que sube con el teclado.
Future<T?> showAppSheet<T>(BuildContext context, {required String title, required WidgetBuilder builder}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: displayStyle(21)),
            const SizedBox(height: 16),
            Builder(builder: builder),
          ],
        ),
      ),
    ),
  );
}

void showToast(ScaffoldMessengerState messenger, String message, {String? actionLabel, VoidCallback? onAction}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 5),
        action: actionLabel == null || onAction == null ? null : SnackBarAction(label: actionLabel, onPressed: onAction),
      ),
    );
}

class MonthPicker extends StatelessWidget {
  const MonthPicker({super.key, required this.month, required this.onChanged, this.allowFuture = true});

  final String month;
  final ValueChanged<String> onChanged;
  final bool allowFuture;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final canGoForward = allowFuture || month.compareTo(currentMonth()) < 0;
    return Container(
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.line)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Mes anterior',
            icon: const Icon(Icons.chevron_left),
            onPressed: () => onChanged(shiftMonth(month, -1)),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 130),
            child: Text(monthLabel(month), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          IconButton(
            tooltip: 'Mes siguiente',
            icon: const Icon(Icons.chevron_right),
            onPressed: canGoForward ? () => onChanged(shiftMonth(month, 1)) : null,
          ),
        ],
      ),
    );
  }
}

class DateField extends StatelessWidget {
  const DateField({super.key, required this.label, required this.value, required this.onChanged, this.error});

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        Material(
          color: c.bg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: error == null ? c.line : c.neg)),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: fromDateKey(value),
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (picked != null) onChanged(toDateKey(picked));
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  Expanded(child: Text(longDate(value))),
                  Icon(Icons.calendar_today_outlined, size: 18, color: c.muted),
                ],
              ),
            ),
          ),
        ),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 5), child: Text(error!, style: TextStyle(fontSize: 12, color: c.neg))),
      ],
    );
  }
}
