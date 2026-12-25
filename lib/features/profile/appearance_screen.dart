import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_prefs.dart';
import '../../core/ui/page.dart';
import '../../core/ui/widgets.dart';

class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final prefs = ref.watch(themePrefsProvider);
    final notifier = ref.read(themePrefsProvider.notifier);
    return PageScaffold(
      title: 'Apariencia',
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Tema'),
              const SizedBox(height: 14),
              Segmented<ThemeMode>(
                value: prefs.mode,
                options: const [
                  AppOption(ThemeMode.system, 'Sistema'),
                  AppOption(ThemeMode.light, 'Claro'),
                  AppOption(ThemeMode.dark, 'Oscuro'),
                ],
                onChanged: notifier.setMode,
              ),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Color de acento'),
              const SizedBox(height: 14),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (final accent in AccentId.values)
                    Semantics(
                      label: accent.label,
                      selected: prefs.accent == accent,
                      button: true,
                      child: GestureDetector(
                        onTap: () => notifier.setAccent(accent),
                        child: Column(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: accent.swatch,
                                shape: BoxShape.circle,
                                border: Border.all(color: prefs.accent == accent ? c.ink : Colors.transparent, width: 2.5),
                              ),
                              child: prefs.accent == accent ? const Icon(Icons.check, color: Colors.white, size: 22) : null,
                            ),
                            const SizedBox(height: 6),
                            Text(accent.label, style: TextStyle(fontSize: 12, color: c.muted)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text('Se guarda en este dispositivo, igual que en la web.', style: TextStyle(fontSize: 12, color: c.muted)),
        ),
      ],
    );
  }
}
