import 'package:flutter/material.dart';

import 'theme/app_colors.dart';

const otherBank = 'otro';

const banks = [
  'Santander',
  'BBVA',
  'CaixaBank',
  'Banco Sabadell',
  'Bankinter',
  'Unicaja',
  'Abanca',
  'Ibercaja',
  'Kutxabank',
  'Cajasiete',
  'Caja Rural',
  'ING',
  'Openbank',
  'EVO Banco',
  'Cetelem',
  'Cofidis',
  'Santander Consumer',
];

// Colores aproximados de cada banco para teñir la tarjeta de la cuenta; sin logotipos.
const _bankThemes = <String, (Color, Color)>{
  'Santander': (Color(0xFFEC0000), Color(0xFFA80000)),
  'BBVA': (Color(0xFF1464A5), Color(0xFF072146)),
  'CaixaBank': (Color(0xFF007EAE), Color(0xFF004A6B)),
  'Banco Sabadell': (Color(0xFF0099DA), Color(0xFF00598A)),
  'Bankinter': (Color(0xFFFF6900), Color(0xFFB84A00)),
  'Unicaja': (Color(0xFF00843D), Color(0xFF00502A)),
  'Abanca': (Color(0xFFD6004C), Color(0xFF7C1B4F)),
  'Ibercaja': (Color(0xFF0058A3), Color(0xFF002F5C)),
  'Kutxabank': (Color(0xFF00A3A1), Color(0xFF005F63)),
  'Cajasiete': (Color(0xFF009EE0), Color(0xFF005A85)),
  'Caja Rural': (Color(0xFF00843D), Color(0xFF005A2A)),
  'ING': (Color(0xFFFF6200), Color(0xFFB34500)),
  'Openbank': (Color(0xFFE4002B), Color(0xFF8F001B)),
  'EVO Banco': (Color(0xFF00B2A9), Color(0xFF006D68)),
  'Cetelem': (Color(0xFF00A859), Color(0xFF00683A)),
  'Cofidis': (Color(0xFFE30613), Color(0xFF8F030C)),
  'Santander Consumer': (Color(0xFFEC0000), Color(0xFFA80000)),
};

LinearGradient bankGradient(AppColors colors, String? bank, int colorIndex) {
  final theme = bank == null ? null : _bankThemes[bank];
  final (from, to) = theme ?? (colors.category(colorIndex), Color.lerp(colors.category(colorIndex), const Color(0xFF0B1410), 0.55)!);
  return LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [from, to]);
}

// Nombre del banco a mostrar y a guardar según lo elegido en el formulario.
String? resolveBank({required String choice, required String other}) {
  final value = choice == otherBank ? other.trim() : choice;
  return value.isEmpty ? null : value;
}
