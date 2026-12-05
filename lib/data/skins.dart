import 'dart:math';

import 'package:flutter/material.dart';

/// A cosmetic color skin applied to the player's character.
class SkinDef {
  const SkinDef({
    required this.id,
    required this.name,
    required this.price,
    required this.swatch,
    this.hue,
    this.tint,
  });

  final String id;
  final String name;
  final int price;
  final Color swatch;
  final double? hue; // hue rotation in degrees
  final List<double>? tint; // monochrome tint (r, g, b multipliers)

  /// 4x5 color matrix, or null for the original colors.
  List<double>? get matrix {
    final h = hue;
    if (h != null) return _hueMatrix(h);
    final t = tint;
    if (t != null) return _monoMatrix(t[0], t[1], t[2]);
    return null;
  }
}

const List<SkinDef> kSkins = [
  SkinDef(id: 'classic', name: 'Classic', price: 0, swatch: Color(0xFFFFFFFF)),
  SkinDef(
      id: 'candy',
      name: 'Candy',
      price: 250,
      swatch: Color(0xFFFF6FD8),
      hue: 250),
  SkinDef(
      id: 'toxic',
      name: 'Toxic',
      price: 350,
      swatch: Color(0xFF8BE04E),
      hue: 80),
  SkinDef(
      id: 'neon',
      name: 'Neon',
      price: 450,
      swatch: Color(0xFF38E8FF),
      hue: 180),
  SkinDef(
      id: 'golden',
      name: 'Golden',
      price: 700,
      swatch: Color(0xFFFFC300),
      tint: [1.15, 0.9, 0.3]),
  SkinDef(
      id: 'shadow',
      name: 'Shadow',
      price: 900,
      swatch: Color(0xFF5B3FA0),
      tint: [0.45, 0.35, 0.75]),
];

SkinDef skinById(String id) =>
    kSkins.firstWhere((s) => s.id == id, orElse: () => kSkins.first);

List<double> _hueMatrix(double deg) {
  final r = deg * pi / 180;
  final c = cos(r);
  final s = sin(r);
  return <double>[
    0.213 + c * 0.787 - s * 0.213,
    0.715 - c * 0.715 - s * 0.715,
    0.072 - c * 0.072 + s * 0.928,
    0,
    0,
    0.213 - c * 0.213 + s * 0.143,
    0.715 + c * 0.285 + s * 0.140,
    0.072 - c * 0.072 - s * 0.283,
    0,
    0,
    0.213 - c * 0.213 - s * 0.787,
    0.715 - c * 0.715 + s * 0.715,
    0.072 + c * 0.928 + s * 0.072,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ];
}

List<double> _monoMatrix(double tr, double tg, double tb) {
  return <double>[
    tr * 0.2126, tr * 0.7152, tr * 0.0722, 0, 0, //
    tg * 0.2126, tg * 0.7152, tg * 0.0722, 0, 0, //
    tb * 0.2126, tb * 0.7152, tb * 0.0722, 0, 0, //
    0, 0, 0, 1, 0,
  ];
}