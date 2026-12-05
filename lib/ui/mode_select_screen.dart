import 'package:flutter/material.dart';

import '../data/modes.dart';
import 'arena_select_screen.dart';
import 'widgets.dart';

class ModeSelectScreen extends StatefulWidget {
  const ModeSelectScreen({super.key});

  @override
  State<ModeSelectScreen> createState() => _ModeSelectScreenState();
}

class _ModeSelectScreenState extends State<ModeSelectScreen> {
  Difficulty _diff = Difficulty.normal;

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
                    const OutlinedText('CHOOSE MODE', size: 26),
                    const Spacer(),
                    for (final d in Difficulty.values)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: _DiffChip(
                          label: difficultyLabel(d),
                          selected: _diff == d,
                          onTap: () => setState(() => _diff = d),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Row(
                    children: [
                      for (final m in kModes)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: _ModeCard(
                              def: m,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ArenaSelectScreen(
                                    mode: m.mode,
                                    difficulty: _diff,
                                  ),
                                ),
                              ),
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

class _DiffChip extends StatelessWidget {
  const _DiffChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFD23F) : const Color(0x66000000),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kInk, width: 3),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: selected ? kInk : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.def, required this.onTap});
  final ModeDef def;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0x66000000),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: kInk, width: 3),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: def.color,
                shape: BoxShape.circle,
                border: Border.all(color: kInk, width: 3),
                boxShadow: const [BoxShadow(color: kInk, offset: Offset(0, 4))],
              ),
              child: Icon(def.icon, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: OutlinedText(def.name.toUpperCase(), size: 18),
            ),
            const SizedBox(height: 6),
            Text(def.desc,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(def.rules,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: Colors.white70)),
            const SizedBox(height: 8),
            const Text('TAP TO CHOOSE',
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