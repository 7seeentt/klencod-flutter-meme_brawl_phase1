import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../core/save_manager.dart';
import '../data/arenas.dart';
import '../game/meme_game.dart';
import 'widgets.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.arena});

  final ArenaDef arena;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final MemeGame _game =
      MemeGame(save: SaveManager.instance, arena: widget.arena);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14102B),
      body: Stack(
        children: [
          GameWidget<MemeGame>(game: _game),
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
                  const SizedBox(width: 10),
                  OutlinedText(widget.arena.name.toUpperCase(), size: 16),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0x99000000),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: kInk, width: 2),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.gps_fixed_rounded,
                            color: Color(0xFFFF4D4D), size: 20),
                        const SizedBox(width: 6),
                        ValueListenableBuilder<int>(
                          valueListenable: _game.kills,
                          builder: (_, k, __) => OutlinedText('$k', size: 20),
                        ),
                        const SizedBox(width: 14),
                        const Icon(Icons.monetization_on_rounded,
                            color: Color(0xFFFFD23F), size: 22),
                        const SizedBox(width: 4),
                        ValueListenableBuilder<int>(
                          valueListenable: _game.coinsEarned,
                          builder: (_, c, __) => OutlinedText('+$c',
                              size: 20, fill: const Color(0xFFFFD23F)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Center(
            child: ValueListenableBuilder<bool>(
              valueListenable: _game.playerDead,
              builder: (_, dead, __) => dead
                  ? const IgnorePointer(
                      child: OutlinedText('KNOCKED OUT! RESPAWNING...',
                          size: 26, fill: Color(0xFFFF4D4D)),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}