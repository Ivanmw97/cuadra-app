import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../../providers/highlight.dart';
import 'motion.dart';
import 'nav_metrics.dart';

class PageScaffold extends ConsumerWidget {
  const PageScaffold({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.floatingActionButton,
    this.trailing,
    this.bottomBar,
    this.gap = 20,
  });

  // Separación entre bloques: 24 dp en las pantallas principales y 20 dp en el resto.
  final double gap;
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final Widget? floatingActionButton;
  final Widget? trailing;
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomBar,
      body: BottomFade(
        enabled: bottomBar == null,
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.only(top: 14, bottom: bottomBar != null ? 24 : contentBottomMargin(context)),
            children: [
              Rise(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: pageMargin(context) - 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (canPop) ...[
                        RoundButton(icon: Icons.arrow_back, tooltip: 'Volver', onTap: () => Navigator.of(context).pop()),
                        const SizedBox(height: 8),
                      ],
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(title, style: displayStyle(30, weight: FontWeight.w600, height: 1.2).copyWith(letterSpacing: -0.5)),
                                  if (subtitle != null) ...[
                                    const SizedBox(height: 2),
                                    Text(subtitle!, style: TextStyle(color: c.muted, fontSize: 13)),
                                  ],
                                ],
                              ),
                            ),
                            ?trailing,
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: gap),
              for (final (i, child) in children.indexed)
                Rise(
                  index: i + 1,
                  child: Padding(padding: EdgeInsets.fromLTRB(pageMargin(context), 0, pageMargin(context), gap), child: child),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// Botón redondo de 44 px del lienzo: neutro (blanco con sombra) o de acción principal (acento).
class RoundButton extends StatelessWidget {
  const RoundButton({super.key, required this.icon, required this.tooltip, required this.onTap, this.primary = false, this.active = false});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool primary;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: primary ? c.accent : c.surface, shape: BoxShape.circle, boxShadow: primary ? null : c.shadow),
            child: Icon(icon, size: 22, color: primary ? c.onAccent : (active ? c.accent : c.ink)),
          ),
        ),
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
        Expanded(
          child: Text(text, style: displayStyle(16, weight: FontWeight.w600)),
        ),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                action!,
                style: TextStyle(color: c.accent, fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ),
      ],
    );
  }
}

// Pantalla de pestaña del lienzo v2: cabecera propia y bloques que suben uno tras otro.
class TabPage extends ConsumerStatefulWidget {
  const TabPage({super.key, required this.header, required this.children, this.gap = 24});

  final Widget header;
  final List<Widget> children;
  final double gap;

  @override
  ConsumerState<TabPage> createState() => _TabPageState();
}

class _TabPageState extends ConsumerState<TabPage> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Un movimiento nuevo suele quedar arriba; si la lista está más abajo, se vuelve al principio para que se vea.
    ref.listen(highlightedMovementProvider, (_, id) {
      if (id != null && _controller.hasClients && _controller.offset > 0) {
        _controller.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
    return Scaffold(
      body: BottomFade(
        child: SafeArea(
          bottom: false,
          child: ListView(
            controller: _controller,
            padding: EdgeInsets.only(top: 8, bottom: contentBottomMargin(context)),
            children: [
              Rise(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: pageMargin(context)),
                  child: widget.header,
                ),
              ),
              SizedBox(height: widget.gap),
              for (final (i, child) in widget.children.indexed)
                Rise(
                  index: i + 1,
                  child: Padding(padding: EdgeInsets.fromLTRB(pageMargin(context), 0, pageMargin(context), widget.gap), child: child),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// Degradado de 32 dp del color de fondo justo encima de la barra flotante, para que la lista no se corte de golpe contra ella.
class BottomFade extends StatelessWidget {
  const BottomFade({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    // Solo hay fundido si hay barra flotante debajo: sin ella (o con una barra propia de la pantalla) sería una franja suelta sobre el contenido.
    // Con el teclado abierto la pantalla se acorta y el fundido caería en mitad del contenido: solo se pinta con la barra a la vista.
    // El contenido va siempre en el mismo sitio del árbol: si cambiara de padre al abrirse el teclado, los campos de texto perderían el foco.
    final show = enabled && NavPresence.of(context) && MediaQuery.viewInsetsOf(context).bottom == 0;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return Stack(
      children: [
        Positioned.fill(child: child),
        if (show)
          Positioned(
            left: 0,
            right: 0,
            bottom: navBottom(context) + navHeight,
            height: 32,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [bg.withValues(alpha: 0), bg]),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
