import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'icons.dart';
import 'motion.dart';
import 'nav_metrics.dart';

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.onTap, this.color});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(24);
    final card = DecoratedBox(
      decoration: BoxDecoration(color: color ?? c.surface, borderRadius: radius, boxShadow: c.shadow),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );
    return onTap == null ? card : Pressable(child: card);
  }
}

enum ButtonKind { primary, secondary, ghost, danger }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = ButtonKind.primary,
    this.icon,
    this.loading = false,
    this.block = false,
    this.height = 48,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonKind kind;
  final IconData? icon;
  final bool loading;
  final bool block;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, fg, side) = switch (kind) {
      ButtonKind.primary => (c.accent, c.onAccent, BorderSide.none),
      ButtonKind.secondary => (c.surface, c.ink, BorderSide(color: c.line)),
      ButtonKind.ghost => (Colors.transparent, c.accent, BorderSide.none),
      ButtonKind.danger => (c.negSoft, c.neg, BorderSide.none),
    };
    final enabled = onPressed != null && !loading;
    final child = Row(
      mainAxisSize: block ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
        else if (icon != null)
          Icon(icon, size: 18),
        if (loading || icon != null) const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
          ),
        ),
      ],
    );
    return Pressable(
      enabled: enabled,
      child: SizedBox(
        width: block ? double.infinity : null,
        height: height,
        child: TextButton(
          onPressed: enabled ? onPressed : null,
          style: TextButton.styleFrom(
            backgroundColor: bg,
            foregroundColor: fg,
            disabledForegroundColor: fg.withValues(alpha: 0.5),
            disabledBackgroundColor: bg == Colors.transparent ? Colors.transparent : bg.withValues(alpha: 0.5),
            side: side,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            shape: const StadiumBorder(),
          ),
          child: child,
        ),
      ),
    );
  }
}

class AppField extends StatelessWidget {
  const AppField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.helper,
    this.error,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.obscure = false,
    this.icon,
    this.suffix,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.autofocus = false,
    this.textCapitalization = TextCapitalization.none,
    this.focusNode,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String label;
  final String? hint;
  final String? helper;
  final String? error;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final bool obscure;
  final IconData? icon;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool autofocus;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          focusNode: focusNode,
          enabled: enabled,
          autofocus: autofocus,
          obscureText: obscure,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          textCapitalization: textCapitalization,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          decoration: InputDecoration(
            hintText: hint,
            errorText: error,
            prefixIcon: icon == null ? null : Icon(icon, size: 18, color: c.muted),
            suffixIcon: suffix,
          ),
        ),
        if (helper != null && error == null)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(helper!, style: TextStyle(fontSize: 12, color: c.muted)),
          ),
      ],
    );
  }
}

class AppOption<T> {
  const AppOption(this.value, this.label);

  final T value;
  final String label;
}

// Selector que abre una hoja con las opciones: más cómodo con el pulgar que un desplegable.
class AppSelect<T> extends StatelessWidget {
  const AppSelect({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.hideLabel = false,
    this.error,
  });

  final String label;
  final T? value;
  final List<AppOption<T>> options;
  final ValueChanged<T> onChanged;
  final bool hideLabel;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final selected = options.where((o) => o.value == value).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!hideLabel) ...[Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)), const SizedBox(height: 6)],
        Material(
          color: c.bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: error == null ? c.line : c.neg),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final picked = await showModalBottomSheet<T>(
                context: context,
                useSafeArea: true,
                isScrollControlled: true,
                useRootNavigator: true,
                builder: (context) => _OptionsSheet<T>(title: label, options: options, value: value),
              );
              if (picked != null) onChanged(picked);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  Expanded(child: Text(selected?.label ?? 'Elegir', overflow: TextOverflow.ellipsis)),
                  Icon(Icons.expand_more, size: 20, color: c.muted),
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

// Lista de opciones en hoja inferior, para chips y otros disparadores que no son un campo.
Future<T?> showOptionsPicker<T>(BuildContext context, {required String title, required List<AppOption<T>> options, T? value}) {
  return showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (context) => _OptionsSheet<T>(title: title, options: options, value: value),
  );
}

class _OptionsSheet<T> extends StatelessWidget {
  const _OptionsSheet({required this.title, required this.options, required this.value});

  final String title;
  final List<AppOption<T>> options;
  final T? value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text(title, style: displayStyle(18)),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final option in options)
                  ListTile(
                    title: Text(option.label),
                    trailing: option.value == value ? Icon(Icons.check, color: c.accent) : null,
                    onTap: () => Navigator.of(context).pop(option.value),
                  ),
                SizedBox(height: sheetBottomMargin(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class Segmented<T> extends StatelessWidget {
  const Segmented({super.key, required this.value, required this.options, required this.onChanged});

  final T value;
  final List<AppOption<T>> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.hover, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          for (final option in options)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(option.value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  alignment: Alignment.center,
                  height: 40,
                  decoration: BoxDecoration(
                    color: option.value == value ? c.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    border: option.value == value ? Border.all(color: c.line) : null,
                  ),
                  child: Text(
                    option.label,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: option.value == value ? c.ink : c.muted),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

enum Tone { good, warn, bad, neutral }

(Color, Color) toneColors(AppColors c, Tone tone) => switch (tone) {
  Tone.good => (c.accentSoft, c.accent),
  Tone.warn => (c.warnSoft, c.warn),
  Tone.bad => (c.negSoft, c.neg),
  Tone.neutral => (c.hover, c.muted),
};

class ToneChip extends StatelessWidget {
  const ToneChip(this.label, {super.key, this.tone = Tone.neutral});

  final String label;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = toneColors(context.colors, tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class AppProgressBar extends StatelessWidget {
  const AppProgressBar({super.key, required this.percent, this.tone = Tone.good});

  final double percent;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fill = switch (tone) {
      Tone.warn => c.warn,
      Tone.bad => c.neg,
      _ => c.accent,
    };
    // La barra se dibuja de izquierda a derecha al entrar.
    return DrawIn(
      builder: (context, progress) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(
          value: ((percent / 100) * progress).clamp(0.0, 1.0),
          minHeight: 8,
          backgroundColor: c.line,
          valueColor: AlwaysStoppedAnimation(fill),
        ),
      ),
    );
  }
}

class CategoryDot extends StatelessWidget {
  const CategoryDot(this.color, {super.key, this.size = 10});

  final int color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: context.colors.category(color), borderRadius: BorderRadius.circular(3)),
  );
}

class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.icon, required this.color, this.size = 40});

  final String icon;
  final int color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tint = context.colors.category(color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: tint.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(size * 0.3)),
      child: Icon(iconData(icon), size: size * 0.5, color: tint),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.text, this.action});

  final IconData icon;
  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(16)),
            child: Icon(icon, color: c.accent),
          ),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: displayStyle(17)),
          const SizedBox(height: 6),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: c.muted, fontSize: 14),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.size = 40, this.colorIndex = 0});

  final String name;
  final double size;
  final int colorIndex;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final initials = parts.isEmpty ? '?' : parts.take(2).map((p) => p[0].toUpperCase()).join();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.category(colorIndex), shape: BoxShape.circle),
      child: Text(initials, style: displayStyle(size * 0.4, color: Colors.white)),
    );
  }
}

class ColorChoice extends StatelessWidget {
  const ColorChoice({super.key, required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      spacing: 14,
      runSpacing: 10,
      children: [
        for (var i = 0; i < 8; i++)
          GestureDetector(
            onTap: () => onChanged(i),
            child: Semantics(
              button: true,
              selected: value == i,
              label: 'Color ${i + 1}',
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: c.category(i),
                  shape: BoxShape.circle,
                  border: Border.all(color: value == i ? c.ink : Colors.transparent, width: 2.5),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class IconChoice extends StatelessWidget {
  const IconChoice({super.key, required this.value, required this.color, required this.onChanged});

  final String value;
  final int color;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final entry in appIcons.entries)
          Tooltip(
            message: entry.value.name,
            child: GestureDetector(
              onTap: () => onChanged(entry.key),
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: value == entry.key ? c.accentSoft : c.hover,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: value == entry.key ? c.accent : Colors.transparent, width: 1.5),
                ),
                child: Icon(entry.value.icon, size: 22, color: value == entry.key ? c.category(color) : c.muted),
              ),
            ),
          ),
      ],
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
  );
}
