import 'package:flutter/material.dart';

import '../../core/ui/motion.dart';

// Cada pestaña entra con un zoom suave: de 0,965 a 1, desvanecida y 10 px más abajo, en 420 ms.
class TabEntry extends StatefulWidget {
  const TabEntry({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<TabEntry> createState() => _TabEntryState();
}

class _TabEntryState extends State<TabEntry> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 420))..value = 1;

  @override
  void didUpdateWidget(TabEntry old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      _controller.duration = motionOff(context) ? reducedDuration : const Duration(milliseconds: 420);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final off = motionOff(context);
    final curved = CurvedAnimation(parent: _controller, curve: off ? Curves.linear : riseCurve);
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) => Opacity(
        opacity: curved.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, off ? 0 : 10 * (1 - curved.value)),
          child: Transform.scale(scale: off ? 1 : 0.965 + 0.035 * curved.value, child: child),
        ),
      ),
      child: widget.child,
    );
  }
}
