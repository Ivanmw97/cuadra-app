import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

// Los archivos del logo solo llevan lo necesario para dibujarse: ni texto, ni metadatos de procedencia, ni manifiestos.
const _drawing = {'IHDR', 'PLTE', 'IDAT', 'IEND', 'tRNS', 'gAMA', 'cHRM', 'sRGB', 'iCCP', 'sBIT', 'bKGD', 'pHYs'};

List<String> chunksOf(File file) {
  final bytes = file.readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  final types = <String>[];
  var offset = 8;
  while (offset < bytes.length) {
    final length = data.getUint32(offset);
    types.add(String.fromCharCodes(bytes.sublist(offset + 4, offset + 8)));
    offset += 12 + length;
  }
  return types;
}

void main() {
  final dir = Directory('assets/brand');

  test('los PNG del logo solo tienen bloques de imagen', () {
    final pngs = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.png')).toList();
    expect(pngs, isNotEmpty);
    for (final file in pngs) {
      final chunks = chunksOf(file);
      expect(chunks.first, 'IHDR', reason: file.path);
      expect(chunks.last, 'IEND', reason: file.path);
      expect(chunks.toSet().difference(_drawing), isEmpty, reason: '${file.path} lleva bloques que no se dibujan');
    }
  });

  test('el SVG del logo no lleva metadatos ni manifiestos', () {
    final svg = File('assets/brand/logo_cuadra.svg').readAsStringSync();
    expect(svg, contains('<rect'));
    expect(svg, isNot(contains('<metadata')));
    expect(svg, isNot(contains('<!--')));
    expect(svg, isNot(contains('c2pa')));
    expect(RegExp(r'[A-Za-z0-9+/=]{200,}').hasMatch(svg), isFalse, reason: 'sin bloques en base64');
  });
}
