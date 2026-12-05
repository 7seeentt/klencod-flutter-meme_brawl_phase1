import 'package:flutter/material.dart';

/// Static definition + stats of a playable character.
class CharacterDef {
  const CharacterDef({
    required this.id,
    required this.name,
    required this.hp,
    required this.damage,
    required this.speed,
    required this.attackCooldown,
    required this.projectileSpeed,
    required this.range,
    required this.projectileRadius,
    required this.shots,
    required this.spread,
    required this.splash,
    required this.price,
    required this.primary,
    required this.projectileColor,
    required this.attackDesc,
    required this.superDesc,
  });

  final String id;
  final String name;
  final int hp;
  final int damage; // per projectile
  final double speed; // px / sec
  final double attackCooldown; // sec
  final double projectileSpeed;
  final double range;
  final double projectileRadius;
  final int shots; // projectiles per attack
  final double spread; // total spread in radians
  final double splash; // 0 = direct hit only
  final int price;
  final Color primary;
  final Color projectileColor;
  final String attackDesc;
  final String superDesc;

  int get totalDamage => damage * shots;
}

const List<CharacterDef> kCharacters = [
  CharacterDef(
    id: 'chad',
    name: 'Giga Chad',
    hp: 4200,
    damage: 9999999,
    speed: 500,
    attackCooldown: 0.85,
    projectileSpeed: 520,
    range: 230,
    projectileRadius: 9,
    shots: 6,
    spread: 0.45,
    splash: 0,
    price: 0,
    primary: Color(0xFF2D6CDF),
    projectileColor: Color(0xFFFFC857),
    attackDesc: 'Fires a close-range burst of 3 heavy knuckle shots.',
    superDesc: 'Iron Will: temporary damage resistance.',
  ),
  CharacterDef(
    id: 'clown',
    name: 'Clown',
    hp: 3200,
    damage: 700,
    speed: 200,
    attackCooldown: 1.0,
    projectileSpeed: 380,
    range: 300,
    projectileRadius: 11,
    shots: 1,
    spread: 0,
    splash: 70,
    price: 800,
    primary: Color(0xFFE63946),
    projectileColor: Color(0xFFFF4D8D),
    attackDesc: 'Lobs a joke bomb that explodes for area damage.',
    superDesc: 'Chaos: fills the arena with bombs.',
  ),
  CharacterDef(
    id: 'frog',
    name: 'Frog',
    hp: 2800,
    damage: 650,
    speed: 210,
    attackCooldown: 0.7,
    projectileSpeed: 650,
    range: 460,
    projectileRadius: 8,
    shots: 1,
    spread: 0,
    splash: 0,
    price: 500,
    primary: Color(0xFF4CAF50),
    projectileColor: Color(0xFF9BE564),
    attackDesc: 'Spits fast long-range goo shots.',
    superDesc: 'Slime Wave: slows nearby enemies.',
  ),
  CharacterDef(
    id: 'skull',
    name: 'Skull',
    hp: 2400,
    damage: 1100,
    speed: 215,
    attackCooldown: 1.2,
    projectileSpeed: 820,
    range: 540,
    projectileRadius: 7,
    shots: 1,
    spread: 0,
    splash: 0,
    price: 1200,
    primary: Color(0xFF8E7DBE),
    projectileColor: Color(0xFFE8E8F0),
    attackDesc: 'Sniper bone shot with huge range and damage.',
    superDesc: 'Ghost Mode: temporary invisibility.',
  ),
  CharacterDef(
    id: 'cat',
    name: 'Cat Meme',
    hp: 2200,
    damage: 280,
    speed: 270,
    attackCooldown: 0.35,
    projectileSpeed: 600,
    range: 280,
    projectileRadius: 6,
    shots: 1,
    spread: 0,
    splash: 0,
    price: 300,
    primary: Color(0xFFFF9F1C),
    projectileColor: Color(0xFFFFD166),
    attackDesc: 'Rapid-fire claw swipes.',
    superDesc: 'Zoomies: lightning-fast dash.',
  ),
];

CharacterDef charById(String id) =>
    kCharacters.firstWhere((c) => c.id == id, orElse: () => kCharacters.first);

const int kMaxHp = 4200;
const int kMaxDamage = 1350;
const double kMaxSpeed = 280;