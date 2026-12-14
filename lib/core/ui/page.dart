import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'widgets.dart';

class PageScaffold extends ConsumerWidget {
  const PageScaffold({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.floatingActionButton,
    this.showSettings = true,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final Widget? floatingActionButton;
  final bool showSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Scaffold(
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: displayStyle(26, height: 1.15)),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(subtitle!, style: TextStyle(color: c.muted, fontSize: 14)),
                      ],
                    ],
                  ),
                ),
                if (showSettings) const SettingsButton(),
              ],
            ),
            const SizedBox(height: 16),
            for (final child in children) ...[child, const SizedBox(height: 16)],
          ],
        ),
      ),
    );
  }
}

class SettingsButton extends ConsumerWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(displayNameProvider);
    final color = ref.watch(profileProvider).value?.avatarColor ?? 0;
    return Semantics(
      button: true,
      label: 'Ajustes',
      child: GestureDetector(
        onTap: () => context.push('/settings'),
        child: UserAvatar(name: name, size: 42, colorIndex: color),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(child: Text(text, style: displayStyle(16, weight: FontWeight.w600))),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(action!, style: TextStyle(color: c.accent, fontWeight: FontWeight.w600, fontSize: 13)),
            ),
          ),
      ],
    );
  }
}
