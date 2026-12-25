import 'package:flutter/material.dart';

import '../format/dates.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'motion.dart';
import 'nav_metrics.dart';
import 'widgets.dart';

// Hoja inferior a pantalla casi completa que sube con el teclado.
Future<T?> showAppSheet<T>(BuildContext context, {required String title, required WidgetBuilder builder}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // En el navegador raíz: queda por encima de la barra flotante, que no se puede pulsar mientras la hoja esté abierta.
    useRootNavigator: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, sheetBottomMargin(sheetContext)),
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

void showToast(
  ScaffoldMessengerState messenger,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(seconds: 5),
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: duration,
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
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(22), boxShadow: c.shadow),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(tooltip: 'Mes anterior', icon: const Icon(Icons.chevron_left), onPressed: () => onChanged(shiftMonth(month, -1))),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 110),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  monthLabel(month),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: error == null ? c.line : c.neg),
          ),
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
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(error!, style: TextStyle(fontSize: 12, color: c.neg)),
          ),
      ],
    );
  }
}

// Píldora de 36 px (44 de zona táctil) con un texto y una flecha; la usan el mes y la cuenta.
class PillChip extends StatelessWidget {
  const PillChip({super.key, required this.label, required this.onTap, this.maxWidth});

  final String label;
  final VoidCallback onTap;
  final double? maxWidth;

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
            widthFactor: 1,
            child: Container(
              height: 36,
              constraints: BoxConstraints(maxWidth: maxWidth ?? double.infinity),
              padding: const EdgeInsets.only(left: 14, right: 8),
              decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(18), boxShadow: c.shadow),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(Icons.expand_more, size: 18, color: c.ink),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Píldora con el mes ("Dic 2026"); al pulsarla se elige de una lista.
class MonthChip extends StatelessWidget {
  const MonthChip({super.key, required this.month, required this.onChanged});

  final String month;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final label = '${shortMonthName(month)[0].toUpperCase()}${shortMonthName(month).substring(1)} ${month.substring(0, 4)}';
    return PillChip(
      label: label,
      onTap: () async {
        final now = currentMonth();
        final months = [for (var i = 3; i >= -23; i--) shiftMonth(now, i)];
        final picked = await showOptionsPicker<String>(
          context,
          title: 'Mes',
          value: month,
          options: [for (final m in months) AppOption(m, monthLabel(m))],
        );
        if (picked != null) onChanged(picked);
      },
    );
  }
}
