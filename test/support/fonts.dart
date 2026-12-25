import 'dart:io';

import 'package:flutter/services.dart';

// Los tests dibujan con una fuente cuadrada (Ahem) mucho más ancha que la real. Aquí se registra Roboto, de la caché del SDK,
// bajo los nombres que usa google_fonts para Inter y Space Grotesk; su ancho se parece al de Inter y da medidas realistas.
Future<void> loadRealisticFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<ByteData> read(String name) async => ByteData.sublistView(await File('$dir/$name').readAsBytes());

  final regular = await read('Roboto-Regular.ttf');
  final medium = await read('Roboto-Medium.ttf');
  final bold = await read('Roboto-Bold.ttf');
  final byVariant = {'regular': regular, '500': medium, '600': bold, '700': bold};

  for (final family in ['Inter', 'SpaceGrotesk']) {
    for (final entry in byVariant.entries) {
      final loader = FontLoader('${family}_${entry.key}')..addFont(Future.value(entry.value));
      await loader.load();
    }
  }
  await (FontLoader('Roboto')..addFont(Future.value(regular))).load();
}
