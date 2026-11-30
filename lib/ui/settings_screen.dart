import 'package:flutter/material.dart';

import '../core/save_manager.dart';
import 'widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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
                        const OutlinedText('SETTINGS', size: 26),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: _panel(
                              children: [
                                _slider('MUSIC', save.musicVolume, save.setMusic),
                                _slider('SOUND FX', save.sfxVolume, save.setSfx),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: const Text('VIBRATION',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w900)),
                                  value: save.vibration,
                                  onChanged: save.setVibration,
                                ),
                                const Text(
                                  'Volume levels are saved now and applied when audio arrives.',
                                  style: TextStyle(
                                      fontSize: 11, color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _panel(
                              children: [
                                const OutlinedText('PLAYER STATS', size: 18),
                                const SizedBox(height: 8),
                                _stat('Level', '${save.level}'),
                                _stat('Total XP', '${save.totalXp}'),
                                _stat('Coins', '${save.coins}'),
                                _stat('Best training kills', '${save.bestKills}'),
                                _stat('Total kills', '${save.totalKills}'),
                                _stat('Wins / Losses',
                                    '${save.wins} / ${save.losses}'),
                                const Spacer(),
                                ChunkyButton(
                                  label: 'RESET PROGRESS',
                                  color: const Color(0xFFE63946),
                                  height: 40,
                                  fontSize: 14,
                                  onTap: () => _confirmReset(context, save),
                                ),
                              ],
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

  Widget _panel({required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0x55000000),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kInk, width: 3),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }

  Widget _slider(String label, double value, Future<void> Function(double) onChanged) {
    return Row(
      children: [
        SizedBox(
          width: 90,
          child: Text(label,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
        ),
        Expanded(
          child: Slider(
            value: value,
            onChanged: (v) => onChanged(v),
            activeColor: const Color(0xFFFFD23F),
          ),
        ),
        SizedBox(width: 36, child: Text('${(value * 100).round()}%')),
      ],
    );
  }

  Widget _stat(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(fontSize: 13)),
          Text(v,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFFD23F))),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, SaveManager save) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset progress?'),
        content: const Text(
            'Coins, XP, unlocked characters and stats will be erased. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Reset')),
        ],
      ),
    );
    if (ok == true) await save.resetProgress();
  }
}
