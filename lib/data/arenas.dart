import 'package:flutter/material.dart';

const double kWorldW = 1400;
const double kWorldH = 800;

class ArenaDef {
  const ArenaDef({
    required this.id,
    required this.name,
    required this.tagline,
    required this.floorA,
    required this.floorB,
    required this.wallTop,
    required this.wallSide,
    required this.wallEdge,
    required this.background,
    required this.obstacles,
  });

  final String id;
  final String name;
  final String tagline;
  final Color floorA;
  final Color floorB;
  final Color wallTop;
  final Color wallSide;
  final Color wallEdge;
  final Color background;
  final List<Rect> obstacles;
}

const List<ArenaDef> kArenas = [
  ArenaDef(
    id: 'park',
    name: 'Meme Park',
    tagline: 'Open grass with a few crates to hide behind.',
    floorA: Color(0xFF4FA85A),
    floorB: Color(0xFF47A053),
    wallTop: Color(0xFFB07A4B),
    wallSide: Color(0xFF7A4E2D),
    wallEdge: Color(0xFF3B2414),
    background: Color(0xFF14102B),
    obstacles: [
      Rect.fromLTWH(300, 200, 120, 60),
      Rect.fromLTWH(980, 540, 120, 60),
      Rect.fromLTWH(620, 100, 160, 50),
      Rect.fromLTWH(620, 650, 160, 50),
      Rect.fromLTWH(200, 560, 60, 160),
      Rect.fromLTWH(1140, 120, 60, 160),
    ],
  ),
  ArenaDef(
    id: 'factory',
    name: 'Toxic Factory',
    tagline: 'Tight corridors and a walled-in center.',
    floorA: Color(0xFF6C7683),
    floorB: Color(0xFF626C79),
    wallTop: Color(0xFFB5D12A),
    wallSide: Color(0xFF5E6B12),
    wallEdge: Color(0xFF232A05),
    background: Color(0xFF0E1A10),
    obstacles: [
      Rect.fromLTWH(250, 150, 40, 200),
      Rect.fromLTWH(250, 450, 40, 200),
      Rect.fromLTWH(1110, 150, 40, 200),
      Rect.fromLTWH(1110, 450, 40, 200),
      Rect.fromLTWH(560, 330, 280, 30),
      Rect.fromLTWH(560, 440, 280, 30),
      Rect.fromLTWH(650, 150, 100, 40),
      Rect.fromLTWH(650, 610, 100, 40),
    ],
  ),
  ArenaDef(
    id: 'chaos',
    name: 'Chaos Arena',
    tagline: 'Scattered blocks everywhere. Pure mayhem.',
    floorA: Color(0xFF7B3FB5),
    floorB: Color(0xFF7137AB),
    wallTop: Color(0xFFFF4D8D),
    wallSide: Color(0xFF9E1F58),
    wallEdge: Color(0xFF3A0B22),
    background: Color(0xFF1B0B2E),
    obstacles: [
      Rect.fromLTWH(200, 150, 80, 80),
      Rect.fromLTWH(400, 350, 80, 80),
      Rect.fromLTWH(200, 570, 80, 80),
      Rect.fromLTWH(620, 200, 60, 60),
      Rect.fromLTWH(720, 540, 60, 60),
      Rect.fromLTWH(920, 350, 80, 80),
      Rect.fromLTWH(1120, 150, 80, 80),
      Rect.fromLTWH(1120, 570, 80, 80),
      Rect.fromLTWH(480, 620, 100, 40),
      Rect.fromLTWH(820, 140, 100, 40),
    ],
  ),
];

ArenaDef arenaById(String id) =>
    kArenas.firstWhere((a) => a.id == id, orElse: () => kArenas.first);