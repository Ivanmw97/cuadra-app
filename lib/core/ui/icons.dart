import 'package:flutter/material.dart';

import '../../domain/models/category.dart';

const iconFallback = 'etiqueta';

// Mismos ids que la web (lib/icons.ts) para que el icono elegido allí se vea aquí.
const appIcons = <String, ({String name, IconData icon})>{
  'casa': (name: 'Casa', icon: Icons.home_outlined),
  'comida': (name: 'Comida', icon: Icons.restaurant_outlined),
  'compra': (name: 'Compra', icon: Icons.shopping_cart_outlined),
  'cafe': (name: 'Café', icon: Icons.coffee_outlined),
  'coche': (name: 'Coche', icon: Icons.directions_car_outlined),
  'gasolina': (name: 'Gasolina', icon: Icons.local_gas_station_outlined),
  'transporte': (name: 'Transporte', icon: Icons.directions_bus_outlined),
  'viaje': (name: 'Viaje', icon: Icons.flight_outlined),
  'ocio': (name: 'Ocio', icon: Icons.celebration_outlined),
  'juegos': (name: 'Juegos', icon: Icons.sports_esports_outlined),
  'cine': (name: 'Cine', icon: Icons.movie_outlined),
  'tele': (name: 'Televisión', icon: Icons.tv_outlined),
  'salud': (name: 'Salud', icon: Icons.favorite_border),
  'gimnasio': (name: 'Gimnasio', icon: Icons.fitness_center_outlined),
  'ropa': (name: 'Ropa', icon: Icons.checkroom_outlined),
  'regalo': (name: 'Regalo', icon: Icons.card_giftcard_outlined),
  'mascota': (name: 'Mascota', icon: Icons.pets_outlined),
  'bebe': (name: 'Bebé', icon: Icons.child_friendly_outlined),
  'familia': (name: 'Familia', icon: Icons.people_outline),
  'estudios': (name: 'Estudios', icon: Icons.school_outlined),
  'libros': (name: 'Libros', icon: Icons.menu_book_outlined),
  'trabajo': (name: 'Trabajo', icon: Icons.work_outline),
  'tecnologia': (name: 'Tecnología', icon: Icons.laptop_outlined),
  'movil': (name: 'Móvil', icon: Icons.smartphone_outlined),
  'internet': (name: 'Internet', icon: Icons.wifi),
  'luz': (name: 'Luz', icon: Icons.bolt_outlined),
  'agua': (name: 'Agua', icon: Icons.water_drop_outlined),
  'reparaciones': (name: 'Reparaciones', icon: Icons.build_outlined),
  'seguro': (name: 'Seguro', icon: Icons.shield_outlined),
  'banco': (name: 'Banco', icon: Icons.account_balance_outlined),
  'tarjeta': (name: 'Tarjeta', icon: Icons.credit_card_outlined),
  'dinero': (name: 'Dinero', icon: Icons.payments_outlined),
  'hucha': (name: 'Hucha', icon: Icons.savings_outlined),
  'recibo': (name: 'Recibo', icon: Icons.receipt_long_outlined),
  'especial': (name: 'Especial', icon: Icons.auto_awesome_outlined),
  iconFallback: (name: 'Etiqueta', icon: Icons.label_outline),
};

const _defaultByName = <String, String>{
  'vivienda': 'casa',
  'comida': 'comida',
  'transporte': 'transporte',
  'ocio': 'ocio',
  'salud': 'salud',
  'suscripciones': 'tele',
  'nómina': 'trabajo',
  'otros ingresos': 'dinero',
  'deudas': 'banco',
  'ahorro': 'hucha',
  'traspasos': 'tarjeta',
  'préstamos': 'banco',
  'espacios compartidos': 'familia',
};

IconData iconData(String? id) => (appIcons[id] ?? appIcons[iconFallback]!).icon;

// Las categorías anteriores a los iconos usan uno según su nombre.
String iconIdFor(Category? category) {
  if (category == null) return iconFallback;
  final icon = category.icon;
  if (icon != null && appIcons.containsKey(icon)) return icon;
  return _defaultByName[category.name.toLowerCase()] ?? iconFallback;
}
