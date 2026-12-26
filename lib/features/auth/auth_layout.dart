import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

// Ancho máximo del contenido en pantallas anchas.
const authMaxWidth = 440.0;

// Escala de texto del sistema sin el tope que la app aplica al resto de pantallas; la coloca la raíz de la app.
class SystemTextScale extends InheritedWidget {
  const SystemTextScale({super.key, required this.scaler, required super.child});

  final TextScaler scaler;

  static TextScaler? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SystemTextScale>()?.scaler;

  @override
  bool updateShouldNotify(SystemTextScale old) => scaler != old.scaler;
}

// Acceso y Registro respetan la escala de texto del sistema entera: lo que no cabe se resuelve con scroll.
class AuthTextScale extends StatelessWidget {
  const AuthTextScale({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scaler = SystemTextScale.maybeOf(context);
    if (scaler == null) return child;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: child,
    );
  }
}

// Medidas que dependen del nivel de compresión de la pantalla (0 = diseño completo).
class AuthSizes extends InheritedWidget {
  const AuthSizes({super.key, required this.level, required super.child});

  final int level;

  static int levelOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AuthSizes>()?.level ?? 0;

  static double field(BuildContext context) => levelOf(context) >= 1 ? 52 : 62;
  static double button(BuildContext context) => levelOf(context) >= 1 ? 52 : 58;
  static double google(BuildContext context) => levelOf(context) >= 1 ? 48 : 56;

  @override
  bool updateShouldNotify(AuthSizes old) => level != old.level;
}

// Hueco vertical flexible: mide `min` y crece hasta `max` según el sobrante, en proporción a `weight`. Sin `weight` y con `max` infinito
// recoge lo que quede tras llenar los demás.
class AuthGap extends LeafRenderObjectWidget {
  const AuthGap({super.key, required this.min, this.max = double.infinity, this.weight = 0});

  final double min;
  final double max;
  final double weight;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderAuthGap(min, max, weight);

  @override
  void updateRenderObject(BuildContext context, RenderAuthGap renderObject) {
    renderObject
      ..min = min
      ..max = max
      ..weight = weight;
  }
}

class RenderAuthGap extends RenderBox {
  RenderAuthGap(this._min, this._max, this._weight);

  double _min;
  double _max;
  double _weight;
  double allocated = 0;

  double get min => _min;
  set min(double value) {
    if (value == _min) return;
    _min = value;
    markParentNeedsLayout();
  }

  double get max => _max;
  set max(double value) {
    if (value == _max) return;
    _max = value;
    markParentNeedsLayout();
  }

  double get weight => _weight;
  set weight(double value) {
    if (value == _weight) return;
    _weight = value;
    markParentNeedsLayout();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest.isFinite ? constraints.biggest : constraints.smallest;

  @override
  double computeMinIntrinsicHeight(double width) => _min;

  @override
  double computeMaxIntrinsicHeight(double width) => _min;
}

class AuthColumnParentData extends ContainerBoxParentData<RenderBox> {}

// Columna a todo el ancho que reparte el alto sobrante entre sus `AuthGap`. Con menos alto que el mínimo, mide lo que miden sus hijos y
// su padre desplaza.
class AuthColumn extends MultiChildRenderObjectWidget {
  const AuthColumn({super.key, super.children});

  @override
  RenderObject createRenderObject(BuildContext context) => RenderAuthColumn();
}

class RenderAuthColumn extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, AuthColumnParentData>, RenderBoxContainerDefaultsMixin<RenderBox, AuthColumnParentData> {
  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! AuthColumnParentData) child.parentData = AuthColumnParentData();
  }

  @override
  double computeMinIntrinsicWidth(double height) => _widest((c) => c.getMinIntrinsicWidth(height));

  @override
  double computeMaxIntrinsicWidth(double height) => _widest((c) => c.getMaxIntrinsicWidth(height));

  double _widest(double Function(RenderBox) measure) {
    var result = 0.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      if (child is! RenderAuthGap) result = math.max(result, measure(child));
    }
    return result;
  }

  @override
  double computeMinIntrinsicHeight(double width) => _sum((c) => c.getMinIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) => _sum((c) => c.getMaxIntrinsicHeight(width));

  double _sum(double Function(RenderBox) measure) {
    var result = 0.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      result += child is RenderAuthGap ? child.min : measure(child);
    }
    return result;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final height = _sum((c) => c.getDryLayout(BoxConstraints(minWidth: width, maxWidth: width)).height);
    return constraints.constrain(Size(width, math.max(height, constraints.minHeight)));
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final fixed = BoxConstraints(minWidth: width, maxWidth: width);
    var natural = 0.0;
    final gaps = <RenderAuthGap>[];
    for (var child = firstChild; child != null; child = childAfter(child)) {
      if (child is RenderAuthGap) {
        child.allocated = child.min;
        natural += child.min;
        gaps.add(child);
      } else {
        child.layout(fixed, parentUsesSize: true);
        natural += child.size.height;
      }
    }
    final height = math.max(natural, constraints.minHeight);
    var free = height - natural;
    // Reparto proporcional al peso de cada hueco, sin pasar de su máximo; lo que sobra se vuelve a repartir entre los que aún caben.
    final weighted = gaps.where((g) => g.weight > 0).toList();
    for (var pass = 0; pass < 8 && free > 0.01; pass++) {
      final open = weighted.where((g) => g.allocated < g.max - 0.01).toList();
      final total = open.fold<double>(0, (sum, g) => sum + g.weight);
      if (total == 0) break;
      var used = 0.0;
      for (final gap in open) {
        final add = math.min(free * gap.weight / total, gap.max - gap.allocated);
        gap.allocated += add;
        used += add;
      }
      free -= used;
    }
    if (free > 0.01) {
      for (final gap in gaps) {
        if (gap.weight == 0 && gap.max.isInfinite) {
          gap.allocated += free;
          break;
        }
      }
    }
    var y = 0.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      (child.parentData! as AuthColumnParentData).offset = Offset(0, y);
      if (child is RenderAuthGap) {
        child.layout(BoxConstraints.tight(Size(width, child.allocated)));
        y += child.allocated;
      } else {
        y += child.size.height;
      }
    }
    size = constraints.constrain(Size(width, y));
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => defaultHitTestChildren(result, position: position);
}

// Contenedor de Acceso y Registro: ocupa el viewport, centra el contenido a un máximo de 440 dp y deja que `AuthColumn` reparta el sobrante.
// El diseño se comprime por niveles (0 = completo) mientras el contenido no quepa; si aun así no cabe, hay scroll. El nivel solo se reevalúa
// cuando cambian pantalla, zonas seguras o texto, nunca por el teclado, para que el árbol no cambie al abrirlo.
class AuthFit extends StatefulWidget {
  const AuthFit({super.key, required this.maxLevel, required this.builder});

  final int maxLevel;
  final List<Widget> Function(BuildContext context, int level) builder;

  @override
  State<AuthFit> createState() => _AuthFitState();
}

class _AuthFitState extends State<AuthFit> {
  final _scroll = ScrollController();
  int _level = 0;
  Object? _signature;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _check() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || MediaQuery.viewInsetsOf(context).bottom > 0 || !_scroll.hasClients) return;
      if (_scroll.position.maxScrollExtent > 0.5 && _level < widget.maxLevel) setState(() => _level++);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthTextScale(
      child: Builder(
        builder: (context) {
          final media = MediaQuery.of(context);
          final signature = Object.hash(media.size, media.padding, media.viewPadding, media.textScaler);
          if (signature != _signature) {
            _signature = signature;
            _level = 0;
          }
          _check();
          return LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              controller: _scroll,
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight, maxWidth: authMaxWidth),
                  child: AuthSizes(
                    level: _level,
                    child: AuthColumn(children: widget.builder(context, _level)),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
