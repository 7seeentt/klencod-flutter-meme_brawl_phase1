import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/characters.dart';
import '../data/skins.dart';

/// Persistent player data (coins, XP, unlocks, skins, stats, settings).
class SaveManager extends ChangeNotifier {
  SaveManager._();
  static final SaveManager instance = SaveManager._();

  static const int startingCoins = 500;

  SharedPreferences? _prefs;

  int coins = startingCoins;
  int totalXp = 0;
  int wins = 0;
  int losses = 0;
  int bestKills = 0;
  int totalKills = 0;
  Set<String> unlocked = {'chad'};
  String selectedId = 'chad';
  Set<String> ownedSkins = {'classic'};
  String selectedSkin = 'classic';
  List<double>? skinMatrix;
  double musicVolume = 0.7;
  double sfxVolume = 0.8;
  bool vibration = true;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _prefs = p;
    coins = p.getInt('coins') ?? startingCoins;
    totalXp = p.getInt('xp') ?? 0;
    wins = p.getInt('wins') ?? 0;
    losses = p.getInt('losses') ?? 0;
    bestKills = p.getInt('bestKills') ?? 0;
    totalKills = p.getInt('totalKills') ?? 0;
    unlocked = (p.getStringList('unlocked') ?? <String>['chad']).toSet();
    unlocked.add('chad');
    selectedId = p.getString('selected') ?? 'chad';
    if (!unlocked.contains(selectedId)) selectedId = 'chad';
    ownedSkins = (p.getStringList('skins') ?? <String>['classic']).toSet();
    ownedSkins.add('classic');
    selectedSkin = p.getString('skin') ?? 'classic';
    if (!ownedSkins.contains(selectedSkin)) selectedSkin = 'classic';
    skinMatrix = skinById(selectedSkin).matrix;
    musicVolume = p.getDouble('music') ?? 0.7;
    sfxVolume = p.getDouble('sfx') ?? 0.8;
    vibration = p.getBool('vibration') ?? true;
    notifyListeners();
  }

  Future<void> _save() async {
    final p = _prefs;
    if (p == null) return;
    await p.setInt('coins', coins);
    await p.setInt('xp', totalXp);
    await p.setInt('wins', wins);
    await p.setInt('losses', losses);
    await p.setInt('bestKills', bestKills);
    await p.setInt('totalKills', totalKills);
    await p.setStringList('unlocked', unlocked.toList());
    await p.setString('selected', selectedId);
    await p.setStringList('skins', ownedSkins.toList());
    await p.setString('skin', selectedSkin);
    await p.setDouble('music', musicVolume);
    await p.setDouble('sfx', sfxVolume);
    await p.setBool('vibration', vibration);
  }

  // ---- level / XP -------------------------------------------------------
  int _need(int level) => 100 + (level - 1) * 50;

  List<int> _levelInfo() {
    int xp = totalXp;
    int level = 1;
    int need = _need(level);
    while (xp >= need) {
      xp -= need;
      level++;
      need = _need(level);
    }
    return [level, xp, need];
  }

  int get level => _levelInfo()[0];
  int get xpInLevel => _levelInfo()[1];
  int get xpNeeded => _levelInfo()[2];

  // ---- progression ------------------------------------------------------
  Future<void> addRewards({int coins = 0, int xp = 0, int kills = 0}) async {
    this.coins += coins;
    totalXp += xp;
    totalKills += kills;
    notifyListeners();
    await _save();
  }

  Future<void> recordBestKills(int kills) async {
    if (kills > bestKills) {
      bestKills = kills;
      notifyListeners();
      await _save();
    }
  }

  Future<void> recordMatch({
    required bool win,
    required int coins,
    required int xp,
    required int kills,
  }) async {
    if (win) {
      wins++;
    } else {
      losses++;
    }
    this.coins += coins;
    totalXp += xp;
    totalKills += kills;
    if (kills > bestKills) bestKills = kills;
    notifyListeners();
    await _save();
  }

  bool isUnlocked(String id) => unlocked.contains(id);

  Future<bool> unlock(CharacterDef def) async {
    if (isUnlocked(def.id)) return true;
    if (coins < def.price) return false;
    coins -= def.price;
    unlocked.add(def.id);
    notifyListeners();
    await _save();
    return true;
  }

  Future<void> select(String id) async {
    if (!isUnlocked(id)) return;
    selectedId = id;
    notifyListeners();
    await _save();
  }

  // ---- skins ------------------------------------------------------------
  bool ownsSkin(String id) => ownedSkins.contains(id);

  Future<bool> buySkin(SkinDef s) async {
    if (ownsSkin(s.id)) return true;
    if (coins < s.price) return false;
    coins -= s.price;
    ownedSkins.add(s.id);
    notifyListeners();
    await _save();
    return true;
  }

  Future<void> equipSkin(String id) async {
    if (!ownsSkin(id)) return;
    selectedSkin = id;
    skinMatrix = skinById(id).matrix;
    notifyListeners();
    await _save();
  }

  // ---- settings ---------------------------------------------------------
  Future<void> setMusic(double v) async {
    musicVolume = v;
    notifyListeners();
    await _save();
  }

  Future<void> setSfx(double v) async {
    sfxVolume = v;
    notifyListeners();
    await _save();
  }

  Future<void> setVibration(bool v) async {
    vibration = v;
    notifyListeners();
    await _save();
  }

  Future<void> resetProgress() async {
    coins = startingCoins;
    totalXp = 0;
    wins = 0;
    losses = 0;
    bestKills = 0;
    totalKills = 0;
    unlocked = {'chad'};
    selectedId = 'chad';
    ownedSkins = {'classic'};
    selectedSkin = 'classic';
    skinMatrix = null;
    notifyListeners();
    await _save();
  }
}