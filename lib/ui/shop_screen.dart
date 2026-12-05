import 'package:flutter/material.dart';

import '../core/save_manager.dart';
import '../core/sound_engine.dart';
import '../data/characters.dart';
import '../data/skins.dart';
import '../game/character_painter.dart';
import 'widgets.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final SaveManager save = SaveManager.instance;
  int _tab = 0;

  void _msg(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
    );
  }

  Future<void> _buySkin(SkinDef s) async {
    final ok = await save.buySkin(s);
    if (!mounted) return;
    if (ok) {
      await save.equipSkin(s.id);
      SoundEngine.instance.unlock();
    } else {
      _msg('Not enough coins. Win coins in matches!');
    }
  }

  Future<void> _buyCharacter(CharacterDef d) async {
    final ok = await save.unlock(d);
    if (!mounted) return;
    if (ok) {
      await save.select(d.id);
      SoundEngine.instance.unlock();
    } else {
      _msg('Not enough coins. Win coins in matches!');
    }
  }

  Widget _tabChip(String label, int index) {
    final sel = _tab == index;
    return GestureDetector(
      onTap: () {
        SoundEngine.instance.click();
        setState(() => _tab = index);
      },
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? const Color(0xFFFFD23F) : const Color(0x66000000),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kInk, width: 3),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: sel ? kInk : Colors.white,
          ),
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
        color: const Color(0x66000000),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kInk, width: 3),
      );

  Widget _skinsTab() {
    final def = charById(save.selectedId);
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: kSkins.length,
      separatorBuilder: (_, __) => const SizedBox(width: 10),
      itemBuilder: (context, i) {
        final s = kSkins[i];
        final owned = save.ownsSkin(s.id);
        final equipped = save.selectedSkin == s.id;
        final m = s.matrix;
        Widget preview = AnimatedCharacter(def: def, size: 110);
        if (m != null) {
          preview = ColorFiltered(
            colorFilter: ColorFilter.matrix(m),
            child: preview,
          );
        }
        Widget button;
        if (equipped) {
          button = const ChunkyButton(
              label: 'EQUIPPED',
              onTap: null,
              height: 38,
              fontSize: 13,
              width: double.infinity);
        } else if (owned) {
          button = ChunkyButton(
            label: 'EQUIP',
            height: 38,
            fontSize: 13,
            width: double.infinity,
            onTap: () {
              SoundEngine.instance.click();
              save.equipSkin(s.id);
            },
          );
        } else {
          button = ChunkyButton(
            label: '${s.price}',
            icon: Icons.monetization_on_rounded,
            color: save.coins >= s.price
                ? const Color(0xFFFFB703)
                : const Color(0xFFE63946),
            height: 38,
            fontSize: 13,
            width: double.infinity,
            onTap: () => _buySkin(s),
          );
        }
        return Container(
          width: 160,
          padding: const EdgeInsets.all(8),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              Expanded(child: Center(child: FittedBox(child: preview))),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: s.swatch,
                      shape: BoxShape.circle,
                      border: Border.all(color: kInk, width: 2),
                    ),
                  ),
                  const SizedBox(width: 6),
                  OutlinedText(s.name.toUpperCase(), size: 15),
                ],
              ),
              const SizedBox(height: 6),
              button,
            ],
          ),
        );
      },
    );
  }

  Widget _charactersTab() {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: kCharacters.length,
      separatorBuilder: (_, __) => const SizedBox(width: 10),
      itemBuilder: (context, i) {
        final d = kCharacters[i];
        final owned = save.isUnlocked(d.id);
        final selected = save.selectedId == d.id;
        Widget button;
        if (selected) {
          button = const ChunkyButton(
              label: 'SELECTED',
              onTap: null,
              height: 38,
              fontSize: 13,
              width: double.infinity);
        } else if (owned) {
          button = ChunkyButton(
            label: 'SELECT',
            height: 38,
            fontSize: 13,
            width: double.infinity,
            onTap: () {
              SoundEngine.instance.click();
              save.select(d.id);
            },
          );
        } else {
          button = ChunkyButton(
            label: '${d.price}',
            icon: Icons.monetization_on_rounded,
            color: save.coins >= d.price
                ? const Color(0xFFFFB703)
                : const Color(0xFFE63946),
            height: 38,
            fontSize: 13,
            width: double.infinity,
            onTap: () => _buyCharacter(d),
          );
        }
        return Container(
          width: 160,
          padding: const EdgeInsets.all(8),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CharacterIcon(def: d, size: 96, locked: !owned),
                      if (!owned)
                        const Icon(Icons.lock_rounded,
                            color: Colors.white, size: 30),
                    ],
                  ),
                ),
              ),
              OutlinedText(d.name.toUpperCase(), size: 15),
              Text('HP ${d.hp}  ·  DMG ${d.totalDamage}',
                  style: const TextStyle(fontSize: 10, color: Colors.white70)),
              const SizedBox(height: 6),
              button,
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: screenBackground(),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: save,
            builder: (context, _) {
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
                        const OutlinedText('SHOP', size: 26),
                        const Spacer(),
                        const Icon(Icons.monetization_on_rounded,
                            color: Color(0xFFFFD23F)),
                        const SizedBox(width: 4),
                        OutlinedText('${save.coins}',
                            size: 20, fill: const Color(0xFFFFD23F)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _tabChip('SKINS', 0),
                        _tabChip('CHARACTERS', 1),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(child: _tab == 0 ? _skinsTab() : _charactersTab()),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}