import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// Píxeles de la pantalla entera (RGBA) para comprobar colores en tests.
Future<({int width, int height, ByteData data})> capturePixels(WidgetTester tester) async {
  final object = tester.renderObject<RenderRepaintBoundary>(find.byType(RepaintBoundary).first);
  return (await tester.runAsync(() async {
    final image = await object.toImage();
    final data = (await image.toByteData())!;
    return (width: image.width, height: image.height, data: data);
  }))!;
}

// Color (0xAARRGGBB) del píxel (x, y) de una captura.
int pixelAt(({int width, int height, ByteData data}) shot, int x, int y) {
  final i = (y * shot.width + x) * 4;
  final r = shot.data.getUint8(i);
  final g = shot.data.getUint8(i + 1);
  final b = shot.data.getUint8(i + 2);
  final a = shot.data.getUint8(i + 3);
  return (a << 24) | (r << 16) | (g << 8) | b;
}
