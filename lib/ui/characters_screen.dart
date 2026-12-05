import 'package:flutter/material.dart';

import '../core/save_manager.dart';
import '../core/sound_engine.dart';
import '../data/characters.dart';
import '../game/character_painter.dart';
import 'widgets.dart';

class CharactersScreen extends StatefulWidget {
  const CharactersScreen({super.key});

  @override
  State<CharactersScreen> createState() => _CharactersScreenState();
}

class _CharactersScreenState extends State<CharactersScreen> {
  late String _viewId = SaveManager.instance.selectedId;

  @override
  Widget build(BuildContext context) {
    final save = SaveManager.instance;
    return Scaffold(
      body: Container(
        decoration: screenBackground(),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: save,
            builder: (context, _) {
              final def = charById(_viewId);
              final unlocked = save.isUnlocked(def.id);
              final isSelected = save.selectedId == def.id;
              final skin = save.skinMatrix;
              Widget big = AnimatedCharacter(
                def: def,
                size: 200,
                locked: !unlocked,
              );
              if (skin != null && unlocked) {
                big = ColorFiltered(
                  colorFilter: ColorFilter.matrix(skin),
                  child: big,
                );
              }
              return Padding(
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
                        const OutlinedText('CHARACTERS', size: 26),
                        const Spacer(),
                        const Icon(Icons.monetization_on_rounded,
                            color: Color(0xFFFFD23F)),
                        const SizedBox(width: 4),
                        OutlinedText('${save.coins}',
                            size: 20, fill: const Color(0xFFFFD23F)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Row(
                        children: [
                          SizedBox(
                            width: 118,
                            child: ListView.builder(
                              itemCount: kCharacters.length,
                              itemBuilder: (context, i) {
                                final c = kCharacters[i];
                                final u = save.isUnlocked(c.id);
                                final sel = c.id == _viewId;
                                return GestureDetector(
                                  onTap: () {
                                    SoundEngine.instance.click();
                                    setState(() => _viewId = c.id);
                                  },
                                  child: Container(
                                    margin: const EdgeInsets.only(
                                        bottom: 8, right: 8),
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: sel
                                          ? const Color(0xFFFFD23F)
                                          : const Color(0x66000000),
                                      borderRadius: BorderRadius.circular(14),
                                      border:
                                          Border.all(color: kInk, width: 3),
                                    ),
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        CharacterIcon(
                                            def: c, size: 76, locked: !u),
                                        if (!u)
                                          const Icon(Icons.lock_rounded,
                                              color: Colors.white, size: 26),
                                        if (save.selectedId == c.id)
                                          const Positioned(
                                            top: 0,
                                            right: 0,
                                            child: Icon(
                                                Icons.check_circle_rounded,
                                                color: Color(0xFF3DDC84),
                                                size: 20),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0x55000000),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: kInk, width: 3),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 4,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Expanded(child: FittedBox(child: big)),
                                        OutlinedText(def.name.toUpperCase(),
                                            size: 22),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 6,
                                    child: SingleChildScrollView(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          StatBar(
                                            label: 'HEALTH',
                                            value: '${def.hp}',
                                            frac: def.hp / kMaxHp,
                                            color: const Color(0xFF4CD964),
                                          ),
                                          StatBar(
                                            label: 'DAMAGE',
                                            value: '${def.totalDamage}',
                                            frac: def.totalDamage / kMaxDamage,
                                            color: const Color(0xFFFF4D4D),
                                          ),
                                          StatBar(
                                            label: 'SPEED',
                                            value: '${def.speed.round()}',
                                            frac: def.speed / kMaxSpeed,
                                            color: const Color(0xFF3A86FF),
                                          ),
                                          const SizedBox(height: 8),
                                          _InfoLine(
                                              title: 'ATTACK',
                                              text: def.attackDesc),
                                          _InfoLine(
                                              title: 'SUPER',
                                              text: def.superDesc),
                                          const SizedBox(height: 10),
                                          _action(def, save, unlocked,
                                              isSelected),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _action(
      CharacterDef def, SaveManager save, bool unlocked, bool isSelected) {
    if (isSelected) {
      return const ChunkyButton(
          label: 'SELECTED', onTap: null, height: 46, fontSize: 18);
    }
    if (unlocked) {
      return ChunkyButton(
        label: 'SELECT',
        height: 46,
        fontSize: 18,
        onTap: () {
          SoundEngine.instance.click();
          save.select(def.id);
        },
      );
    }
    final canBuy = save.coins >= def.price;
    return ChunkyButton(
      label: 'UNLOCK  ${def.price}',
      icon: Icons.monetization_on_rounded,
      color: canBuy ? const Color(0xFFFFB703) : const Color(0xFFE63946),
      height: 46,
      fontSize: 18,
      onTap: () async {
        final ok = await save.unlock(def);
        if (!mounted) return;
        if (ok) {
          await save.select(def.id);
          SoundEngine.instance.unlock();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Not enough coins. Win coins in matches!'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      },
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.title, required this.text});
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 12, color: Colors.white),
          children: [
            TextSpan(
              text: '$title  ',
              style: const TextStyle(
                  fontWeight: FontWeight.w900, color: Color(0xFFFFD23F)),
            ),
            TextSpan(text: text),
          ],
        ),
      ),
    );
  }
}