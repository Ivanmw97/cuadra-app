import 'package:flutter/material.dart';

enum ArtSet { card, loan, goal, space }

class ArtSpec {
  const ArtSpec(this.id, this.name, this.text, {required this.base, this.shine = false});

  final String id;
  final String name;
  // Color del texto que va encima de la portada.
  final Color text;
  // Color medio de la portada, medido al pintarla: con él se comprueba que el texto se lea (4,5:1).
  final Color base;
  final bool shine;
}

// Mismos ids y nombres que la web (lib/cardSkins.ts y lib/covers.ts): el diseño elegido allí se ve igual aquí.
const artSpecs = <ArtSet, List<ArtSpec>>{
  ArtSet.card: [
    ArtSpec('esmeralda', 'Esmeralda nocturna', Color(0xFFF8FAFC), base: Color(0xFF093B2D), shine: true),
    ArtSpec('obsidiana', 'Cota de obsidiana', Color(0xFFE2E8F0), base: Color(0xFF0A0E0D)),
    ArtSpec('jade', 'Cristal de jade', Color(0xFFFFFFFF), base: Color(0xFF0E3B39), shine: true),
    ArtSpec('lingote', 'Lingote satinado', Color(0xFF1C1917), base: Color(0xFFCCA75A), shine: true),
    ArtSpec('carbono', 'Malla carbono', Color(0xFFF1F5F9), base: Color(0xFF131718)),
    ArtSpec('abisales', 'Ondas abisales', Color(0xFFF8FAFC), base: Color(0xFF141E32), shine: true),
    ArtSpec('alabastro', 'Alabastro puro', Color(0xFF0F172A), base: Color(0xFFF0FAF7)),
    ArtSpec('borgona', 'Aura borgoña', Color(0xFFFDF2F8), base: Color(0xFF2E0B1A), shine: true),
  ],
  ArtSet.loan: [
    ArtSpec('planos', 'Planos', Color(0xFFEFF6FF), base: Color(0xFF122A55)),
    ArtSpec('asfalto', 'Asfalto', Color(0xFFF9FAFB), base: Color(0xFF222526)),
    ArtSpec('horizonte', 'Horizonte', Color(0xFFFFFFFF), base: Color(0xFF94324F)),
    ArtSpec('cobalto', 'Cobalto', Color(0xFFFFFFFF), base: Color(0xFF274CB5)),
    ArtSpec('arena', 'Arena', Color(0xFF3B2A12), base: Color(0xFFEDDDBB)),
    ArtSpec('grafito', 'Grafito', Color(0xFFE5E7EB), base: Color(0xFF1F232A)),
    ArtSpec('coral', 'Coral', Color(0xFFFFFFFF), base: Color(0xFFDB379A)),
    ArtSpec('bosque', 'Bosque', Color(0xFFF0FDF4), base: Color(0xFF16542F)),
  ],
  ArtSet.goal: [
    ArtSpec('amanecer', 'Amanecer', Color(0xFFFFFFFF), base: Color(0xFF892455)),
    ArtSpec('montanas', 'Montañas', Color(0xFF0C4A6E), base: Color(0xFF97C4DC)),
    ArtSpec('oceano', 'Océano', Color(0xFFF0F9FF), base: Color(0xFF1D82B4)),
    ArtSpec('confeti', 'Confeti', Color(0xFF431407), base: Color(0xFFFBF1E8)),
    ArtSpec('aurora', 'Aurora', Color(0xFFFFFFFF), base: Color(0xFF1C2F3E)),
    ArtSpec('menta', 'Menta', Color(0xFF064E3B), base: Color(0xFF6DEBDA)),
    ArtSpec('lavanda', 'Lavanda', Color(0xFF3B0764), base: Color(0xFFD3C1F9)),
    ArtSpec('desierto', 'Desierto', Color(0xFF7C2D12), base: Color(0xFFF8B980)),
  ],
  ArtSet.space: [
    ArtSpec('mosaico', 'Mosaico', Color(0xFFF0FDFA), base: Color(0xFF1A5C58)),
    ArtSpec('tablero', 'Tablero', Color(0xFFF8FAFC), base: Color(0xFF172033)),
    ArtSpec('burbujas', 'Burbujas', Color(0xFFFFFFFF), base: Color(0xFF2E6DCC)),
    ArtSpec('rayas', 'Rayas', Color(0xFF451A03), base: Color(0xFFFDDD6C)),
    ArtSpec('prisma', 'Prisma', Color(0xFFFFFFFF), base: Color(0xFF4080F5)),
    ArtSpec('noche', 'Noche', Color(0xFFE0E7FF), base: Color(0xFF151639)),
    ArtSpec('ladrillo', 'Ladrillo', Color(0xFFFFF7ED), base: Color(0xFFBC3F0C)),
    ArtSpec('selva', 'Selva', Color(0xFFF0FDF4), base: Color(0xFF0B5126)),
  ],
};

// Un id desconocido o ausente cae en el primero, como en la web.
ArtSpec artOf(ArtSet set, String? id) {
  final list = artSpecs[set]!;
  return list.firstWhere((s) => s.id == id, orElse: () => list.first);
}

// Elección estable para registros antiguos sin diseño: depende solo de la clave.
ArtSpec artByKey(ArtSet set, String key) {
  final list = artSpecs[set]!;
  final sum = key.codeUnits.fold(0, (a, b) => a + b);
  return list[sum % list.length];
}
