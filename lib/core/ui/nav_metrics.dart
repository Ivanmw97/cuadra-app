import 'dart:math' as math;

import 'package:flutter/widgets.dart';

// Distancia del borde inferior a la barra flotante: 22 px, o el área segura si es mayor.
double navBottom(BuildContext context) => math.max(22, MediaQuery.viewPaddingOf(context).bottom);

// Alto de la barra flotante y lo que el botón + sobresale por encima de ella.
const navHeight = 64.0;
const navPlusRise = 28.0;
const navPlusSize = 64.0;

// El shell avisa a todo lo que pinta debajo de que la barra flotante está encima. Las pantallas que se abren en el navegador raíz
// (por ejemplo editar el perfil) quedan fuera de él: no hay barra que esquivar. Con `visible` falso la barra existe pero está
// apartada (durante la búsqueda), así que tampoco hay nada que esquivar.
class NavPresence extends InheritedWidget {
  const NavPresence({super.key, required super.child, this.visible = true});

  final bool visible;

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<NavPresence>()?.visible ?? false;

  @override
  bool updateShouldNotify(NavPresence oldWidget) => oldWidget.visible != visible;
}

// Único margen inferior de la app para contenido con scroll: con barra flotante, su alto + el área segura + 24 dp (el botón +, que
// sobresale, queda dentro de la cuenta); sin ella, el área segura + 24 dp.
double contentBottomMargin(BuildContext context) =>
    NavPresence.of(context) ? navBottom(context) + navHeight + navPlusRise + 24 : MediaQuery.viewPaddingOf(context).bottom + 24;

// Margen inferior de hojas y formularios, que se abren en el navegador raíz por encima de la barra flotante: el área segura del sistema
// (o el teclado, que ya la incluye) y 16 dp. No cuentan el alto de la barra flotante.
double sheetBottomMargin(BuildContext context) {
  final media = MediaQuery.of(context);
  return (media.viewInsets.bottom > 0 ? 0 : media.viewPadding.bottom) + 16;
}

// Margen lateral de las pantallas: 24 dp, o 20 dp si el ancho es menor de 340 dp.
double pageMargin(BuildContext context) => MediaQuery.sizeOf(context).width < 340 ? 20 : 24;
