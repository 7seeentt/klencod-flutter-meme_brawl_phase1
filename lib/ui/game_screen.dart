import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../core/save_manager.dart';
import '../data/arenas.dart';
import '../data/modes.dart';
import '../game/meme_game.dart';
import 'widgets.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.arena,
    required this.mode,
    required this.difficulty,
  });

  final ArenaDef arena;
  final GameMode mode;
  final Difficulty difficulty;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late MemeGame _game = _make();

  MemeGame _make() => MemeGame(
        save: SaveManager.instance,
        arena: widget.arena,
        mode: widget.mode,
        difficulty: widget.difficulty,
      );

  void _rematch() {
    setState(() {
      _game = _make();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14102B),
      body: Stack(
        children: [
          GameWidget<MemeGame>(key: ObjectKey(_game), game: _game),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RoundIconButton(
                    icon: Icons.close_rounded,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0x99000000),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: kInk, width: 2),
                    ),
                    child: ValueListenableBuilder<String>(
                      valueListenable: _game.hud,
                      builder: (_, text, __) => OutlinedText(text, size: 15),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_game.respawns)
            Center(
              child: ValueListenableBuilder<bool>(
                valueListenable: _game.playerDead,
                builder: (_, dead, __) => dead
                    ? const IgnorePointer(
                        child: OutlinedText('KNOCKED OUT! RESPAWNING...',
                            size: 24, fill: Color(0xFFFF4D4D)),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ValueListenableBuilder<MatchResult?>(
            valueListenable: _game.result,
            builder: (_, r, __) {
              if (r == null) return const SizedBox.shrink();
              return _ResultPanel(
                r: r,
                onRematch: _rematch,
                onMenu: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({
    required this.r,
    required this.onRematch,
    required this.onMenu,
  });

  final MatchResult r;
  final VoidCallback onRematch;
  final VoidCallback onMenu;

  Widget _stat(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 120,
            child: Text(k,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w900)),
          ),
          Text(v,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFFD23F))),
        ],
      ),
    );
  }

  Widget _row(RankRow row) {
    return Container(
      margin: const EdgeInsets.only(bottom: 3),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: row.isPlayer ? const Color(0x55FFD23F) : const Color(0x33FFFFFF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text('#${row.place}',
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w900)),
          ),
          Expanded(
            child: Text(row.name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: row.isPlayer ? FontWeight.w900 : FontWeight.w600)),
          ),
          Text('${row.kills} KO',
              style: const TextStyle(fontSize: 11, color: Colors.white70)),
          if (r.scoreLabel.isNotEmpty) ...[
            const SizedBox(width: 8),
            Text('${row.score} ${r.scoreLabel}',
                style: const TextStyle(
                    fontSize: 11, color: Color(0xFFFFD23F))),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xCC000000),
      child: SafeArea(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 620, maxHeight: 330),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF3B1C8C), Color(0xFFB5179E)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kInk, width: 4),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OutlinedText(
                          r.title,
                          size: 34,
                          fill: r.victory
                              ? const Color(0xFFFFD23F)
                              : const Color(0xFFFF4D4D),
                        ),
                        Text(r.subtitle,
                            style: const TextStyle(
                                fontSize: 13, color: Colors.white70)),
                        const SizedBox(height: 8),
                        _stat('ELIMINATIONS', '${r.kills}'),
                        _stat('COINS EARNED', '+${r.coins}'),
                        _stat('XP EARNED', '+${r.xp}'),
                        const SizedBox(height: 10),
                        ChunkyButton(
                          label: 'REMATCH',
                          icon: Icons.replay_rounded,
                          height: 42,
                          fontSize: 16,
                          width: 200,
                          onTap: onRematch,
                        ),
                        const SizedBox(height: 8),
                        ChunkyButton(
                          label: 'MAIN MENU',
                          icon: Icons.home_rounded,
                          color: const Color(0xFF3A86FF),
                          height: 42,
                          fontSize: 16,
                          width: 200,
                          onTap: onMenu,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 4,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0x55000000),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListView(
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(bottom: 6),
                          child: Text('RANKING',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w900)),
                        ),
                        for (final row in r.ranking) _row(row),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}