import 'package:flutter/material.dart';

enum GameMode { solo, coinRush, zoneControl }

enum Difficulty { easy, normal, hard }

String difficultyLabel(Difficulty d) {
  switch (d) {
    case Difficulty.easy:
      return 'EASY';
    case Difficulty.normal:
      return 'NORMAL';
    case Difficulty.hard:
      return 'HARD';
  }
}

class ModeDef {
  const ModeDef({
    required this.mode,
    required this.name,
    required this.desc,
    required this.rules,
    required this.color,
    required this.icon,
  });

  final GameMode mode;
  final String name;
  final String desc;
  final String rules;
  final Color color;
  final IconData icon;
}

const List<ModeDef> kModes = [
  ModeDef(
    mode: GameMode.solo,
    name: 'Solo Survival',
    desc: 'You vs 10 bots. Last one standing wins.',
    rules: 'The arena shrinks over time. No respawns.',
    color: Color(0xFFE63946),
    icon: Icons.emoji_events_rounded,
  ),
  ModeDef(
    mode: GameMode.coinRush,
    name: 'Coin Rush',
    desc: 'Collect 20 coins before anyone else.',
    rules: 'Knocked-out fighters drop coins. 3 min limit.',
    color: Color(0xFFFFB703),
    icon: Icons.monetization_on_rounded,
  ),
  ModeDef(
    mode: GameMode.zoneControl,
    name: 'Zone Control',
    desc: '3 vs 3. Hold the zone to score.',
    rules: 'First team to 100 points wins. 3 min limit.',
    color: Color(0xFF3A86FF),
    icon: Icons.flag_rounded,
  ),
];

ModeDef modeDef(GameMode m) => kModes.firstWhere((d) => d.mode == m);

class RankRow {
  const RankRow({
    required this.name,
    required this.place,
    required this.kills,
    required this.score,
    required this.isPlayer,
    required this.team,
  });

  final String name;
  final int place;
  final int kills;
  final int score;
  final bool isPlayer;
  final int team;
}

class MatchResult {
  const MatchResult({
    required this.victory,
    required this.title,
    required this.subtitle,
    required this.scoreLabel,
    required this.place,
    required this.kills,
    required this.coins,
    required this.xp,
    required this.ranking,
  });

  final bool victory;
  final String title;
  final String subtitle;
  final String scoreLabel;
  final int place;
  final int kills;
  final int coins;
  final int xp;
  final List<RankRow> ranking;
}