import 'dart:math';

import 'package:flutter/material.dart';

import '../data/arenas.dart';
import '../data/modes.dart';
import 'game_screen.dart';
import 'widgets.dart';

class ArenaSelectScreen extends StatelessWidget {
  const ArenaSelectScreen({
    super.key,
    required this.mode,
    required this.difficulty,
  });

  final GameMode mode;
  final Difficulty difficulty;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: screenBackground(),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    RoundIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 12),
                    const OutlinedText('CHOOSE ARENA', size: 26),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Row(
                    children: [
                      for (final a in kArenas)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: _ArenaCard(
                              arena: a,
                              mode: mode,
                              difficulty: difficulty,
                            ),
                          ),
                        ),
                    ],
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

class _ArenaCard extends StatelessWidget {
  const _ArenaCard({
    required this.arena,
    required this.mode,
    required this.difficulty,
  });

  final ArenaDef arena;
  final GameMode mode;
  final Difficulty difficulty;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => GameScreen(
            arena: arena,
            mode: mode,
            difficulty: difficulty,
          ),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0x66000000),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: kInk, width: 3),
        ),
        child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: CustomPaint(
                  painter: _ArenaPreview(arena),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: OutlinedText(arena.name.toUpperCase(), size: 18),
            ),
            const SizedBox(height: 2),
            Text(
              arena.tagline,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
            const SizedBox(height: 4),
            const Text('TAP TO PLAY',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFFD23F))),
          ],
        ),
      ),
    );
  }
}

class _ArenaPreview extends CustomPainter {
  _ArenaPreview(this.a);
  final ArenaDef a;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = a.background);
    final s = min(size.width / kWorldW, size.height / kWorldH);
    final w = kWorldW * s;
    final h = kWorldH * s;
    canvas.save();
    canvas.translate((size.width - w) / 2, (size.height - h) / 2);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = a.floorA);
    final tb = Paint()..color = a.floorB;
    for (int y = 0; y < 8; y++) {
      for (int x = 0; x < 14; x++) {
        if ((x + y) % 2 == 1) {
          canvas.drawRect(
              Rect.fromLTWH(x * 100 * s, y * 100 * s, 100 * s, 100 * s), tb);
        }
      }
    }
    final edge = Paint()
      ..color = a.wallEdge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final r in a.obstacles) {
      final rr = Rect.fromLTWH(r.left * s, r.top * s, r.width * s, r.height * s);
      canvas.drawRect(rr, Paint()..color = a.wallTop);
      canvas.drawRect(rr, edge);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..color = a.wallEdge
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ArenaPreview old) => old.a != a;
}