import 'dart:math';

import 'package:flutter/material.dart';

import '../core/save_manager.dart';
import '../core/sound_engine.dart';
import '../data/characters.dart';
import '../game/character_painter.dart';
import 'characters_screen.dart';
import 'mode_select_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';
import 'widgets.dart';

class MainMenu extends StatefulWidget {
  const MainMenu({super.key});

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  )..repeat();

  @override
  void initState() {
    super.initState();
    SoundEngine.instance.init(SaveManager.instance).then((_) {
      SoundEngine.instance.playMenuMusic();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _go(Widget screen) async {
    SoundEngine.instance.click();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    SoundEngine.instance.playMenuMusic();
  }

  @override
  Widget build(BuildContext context) {
    final save = SaveManager.instance;
    return Scaffold(
      body: ListenableBuilder(
        listenable: save,
        builder: (context, _) {
          final def = charById(save.selectedId);
          final skin = save.skinMatrix;
          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: MenuBackdropPainter(_c)),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _LevelChip(save: save),
                          const Spacer(),
                          _CoinChip(coins: save.coins),
                        ],
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Transform.rotate(
                                      angle: -0.06,
                                      child: const Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          OutlinedText('MEME',
                                              size: 60,
                                              fill: Color(0xFFFFD23F)),
                                          OutlinedText('BRAWL',
                                              size: 60,
                                              fill: Color(0xFFFF4D8D)),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    ChunkyButton(
                                      label: 'PLAY',
                                      icon: Icons.play_arrow_rounded,
                                      width: 340,
                                      height: 62,
                                      fontSize: 26,
                                      onTap: () => _go(const ModeSelectScreen()),
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        ChunkyButton(
                                          label: 'CHARACTERS',
                                          icon: Icons.groups_rounded,
                                          color: const Color(0xFF3A86FF),
                                          fontSize: 14,
                                          onTap: () =>
                                              _go(const CharactersScreen()),
                                        ),
                                        const SizedBox(width: 10),
                                        ChunkyButton(
                                          label: 'SHOP',
                                          icon: Icons.storefront_rounded,
                                          color: const Color(0xFFB5179E),
                                          fontSize: 14,
                                          onTap: () => _go(const ShopScreen()),
                                        ),
                                        const SizedBox(width: 10),
                                        ChunkyButton(
                                          label: 'SETTINGS',
                                          icon: Icons.settings_rounded,
                                          color: const Color(0xFFFF9F1C),
                                          fontSize: 14,
                                          onTap: () =>
                                              _go(const SettingsScreen()),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 4,
                              child: LayoutBuilder(
                                builder: (context, cons) {
                                  final s = min(cons.maxHeight - 44,
                                          cons.maxWidth)
                                      .clamp(80.0, 300.0)
                                      .toDouble();
                                  Widget preview =
                                      AnimatedCharacter(def: def, size: s);
                                  if (skin != null) {
                                    preview = ColorFiltered(
                                      colorFilter: ColorFilter.matrix(skin),
                                      child: preview,
                                    );
                                  }
                                  return Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      preview,
                                      OutlinedText(def.name.toUpperCase(),
                                          size: 24, fill: Colors.white),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({required this.save});
  final SaveManager save;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
      decoration: BoxDecoration(
        color: const Color(0x99000000),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: kInk, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFFFD23F),
              shape: BoxShape.circle,
              border: Border.all(color: kInk, width: 2),
            ),
            child: Text('${save.level}',
                style: const TextStyle(
                    fontWeight: FontWeight.w900, color: kInk, fontSize: 16)),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 110,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: save.xpInLevel / save.xpNeeded,
                    minHeight: 8,
                    backgroundColor: Colors.white24,
                    color: const Color(0xFF3DDC84),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text('XP ${save.xpInLevel}/${save.xpNeeded}',
                  style: const TextStyle(
                      fontSize: 10, fontWeight: FontWeight.w800)),
            ],
          ),
        ],
      ),
    );
  }
}

class _CoinChip extends StatelessWidget {
  const _CoinChip({required this.coins});
  final int coins;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x99000000),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: kInk, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.monetization_on_rounded,
              color: Color(0xFFFFD23F), size: 26),
          const SizedBox(width: 6),
          OutlinedText('$coins', size: 20, fill: const Color(0xFFFFD23F)),
        ],
      ),
    );
  }
}

/// Animated menu background: gradient, scrolling stripes, floating characters.
class MenuBackdropPainter extends CustomPainter {
  MenuBackdropPainter(this.anim) : super(repaint: anim);
  final Animation<double> anim;

  static const List<Offset> _spots = [
    Offset(0.52, 0.30),
    Offset(0.88, 0.72),
    Offset(0.60, 0.80),
    Offset(0.92, 0.28),
    Offset(0.72, 0.55),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3B1C8C), Color(0xFFB5179E)],
        ).createShader(rect),
    );

    // scrolling diagonal stripes (seamless loop)
    canvas.save();
    canvas.clipRect(rect);
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-0.5);
    const stripe = 70.0;
    final shift = anim.value * stripe * 2;
    final span = size.longestSide * 1.6;
    final p = Paint()..color = const Color(0x14FFFFFF);
    for (double x = -span; x < span; x += stripe * 2) {
      canvas.drawRect(Rect.fromLTWH(x + shift, -span, stripe, span * 2), p);
    }
    canvas.restore();

    // floating characters
    final v = anim.value;
    for (int i = 0; i < kCharacters.length; i++) {
      final ph = i / kCharacters.length;
      final spot = _spots[i];
      final x = size.width * spot.dx + sin(2 * pi * (v + ph)) * 18;
      final y = size.height * spot.dy + cos(2 * pi * (v * 2 + ph)) * 14;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(sin(2 * pi * (v * 3 + ph)) * 0.15);
      paintCharacter(canvas, kCharacters[i], 30 + (i % 2) * 6, time: v * 20);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant MenuBackdropPainter old) => false;
}