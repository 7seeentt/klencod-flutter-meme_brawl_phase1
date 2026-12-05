import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame/input.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/save_manager.dart';
import '../core/sound_engine.dart';
import '../data/arenas.dart';
import '../data/characters.dart';
import '../data/modes.dart';
import 'character_painter.dart';

/// Full match: player + bots, three game modes, supers, sounds, results.
class MemeGame extends FlameGame {
  MemeGame({
    required this.save,
    required this.arena,
    required this.mode,
    required this.difficulty,
  });

  final SaveManager save;
  final ArenaDef arena;
  final GameMode mode;
  final Difficulty difficulty;

  static const double worldW = kWorldW;
  static const double worldH = kWorldH;
  static const double viewH = 450;
  static const double respawnTime = 3;
  static const int coinTarget = 20;
  static const double zoneTarget = 100;
  static const double timeLimit = 180;
  static const double controlRadius = 120;

  final Random rng = Random();
  final List<Rect> walls = [];
  final List<Fighter> fighters = [];
  final List<CoinPickup> coins = [];
  final ValueNotifier<String> hud = ValueNotifier<String>('');
  final ValueNotifier<bool> playerDead = ValueNotifier<bool>(false);
  final ValueNotifier<MatchResult?> result = ValueNotifier<MatchResult?>(null);

  late final JoystickComponent joystick;
  late final PlayerFighter player;
  bool attackHeld = false;
  bool finished = false;
  double elapsed = 0;
  double endTimer = -1;
  bool pendingVictory = false;
  double hudTimer = 0;
  double coinTimer = 0;

  double zoneRadius = 820;
  final List<double> teamScore = [0.0, 0.0];
  int controlState = -1; // -1 none, 0 / 1 team, 2 contested

  bool get respawns => mode != GameMode.solo;
  Vector2 get spawnPoint => Vector2(worldW / 2, worldH / 2);
  Vector2 get zoneCenter => spawnPoint;

  @override
  Color backgroundColor() => arena.background;

  @override
  Future<void> onLoad() async {
    SoundEngine.instance.playBattleMusic();

    walls.addAll(const [
      Rect.fromLTWH(-40, -40, worldW + 80, 40),
      Rect.fromLTWH(-40, worldH, worldW + 80, 40),
      Rect.fromLTWH(-40, 0, 40, worldH),
      Rect.fromLTWH(worldW, 0, 40, worldH),
    ]);
    walls.addAll(arena.obstacles);
    await world.add(ArenaComponent(arena, walls));
    if (mode == GameMode.solo) await world.add(ShrinkZoneComponent());
    if (mode == GameMode.zoneControl) await world.add(ControlZoneComponent());

    joystick = JoystickComponent(
      knob: CircleComponent(
        radius: 26,
        paint: Paint()..color = const Color(0xFFFFD23F),
      ),
      background: CircleComponent(
        radius: 64,
        paint: Paint()..color = const Color(0x55FFFFFF),
      ),
      margin: const EdgeInsets.only(left: 44, bottom: 36),
    );

    await _spawnFighters();
    if (mode == GameMode.coinRush) {
      for (int i = 0; i < 20; i++) {
        _spawnCoin(randomFreeSpot());
      }
    }

    final attackButton = HudButtonComponent(
      button: RoundButton(color: const Color(0xFFFF4D4D)),
      buttonDown: RoundButton(color: const Color(0xFFB02A2A), pressed: true),
      margin: const EdgeInsets.only(right: 44, bottom: 36),
      onPressed: () => attackHeld = true,
      onReleased: () => attackHeld = false,
      onCancelled: () => attackHeld = false,
    );
    final superButton = HudButtonComponent(
      button: SuperButtonGraphic(),
      buttonDown: SuperButtonGraphic(pressed: true),
      margin: const EdgeInsets.only(right: 160, bottom: 44),
      onPressed: () => player.useSuper(),
    );
    await camera.viewport.addAll([joystick, attackButton, superButton]);

    camera.viewfinder.anchor = Anchor.center;
    camera.follow(player);
    _applyZoom(size);
    _updateHud();
  }

  Future<void> _spawnFighters() async {
    const names = [
      'Doge',
      'Karen',
      'Pepe',
      'Gigabyte',
      'Sussy',
      'Stonks',
      'Bonk',
      'Yeet',
      'Moai',
      'Rickroll',
    ];
    player = PlayerFighter(
      def: charById(save.selectedId),
      team: 0,
      name: 'YOU',
    );
    fighters.add(player);
    final botCount = mode == GameMode.solo ? 10 : 5;
    for (int i = 0; i < botCount; i++) {
      final team = mode == GameMode.zoneControl ? (i < 2 ? 0 : 1) : i + 1;
      fighters.add(BotFighter(
        def: kCharacters[rng.nextInt(kCharacters.length)],
        team: team,
        name: names[i],
        level: difficulty,
      ));
    }
    final n = fighters.length;
    int t0 = 0;
    int t1 = 0;
    for (int i = 0; i < n; i++) {
      final f = fighters[i];
      Vector2 p;
      if (mode == GameMode.zoneControl) {
        if (f.team == 0) {
          p = Vector2(170, 250 + 150.0 * t0);
          t0++;
        } else {
          p = Vector2(worldW - 170, 250 + 150.0 * t1);
          t1++;
        }
      } else {
        final ang = i * 2 * pi / n;
        p = Vector2(worldW / 2 + cos(ang) * 520, worldH / 2 + sin(ang) * 280);
      }
      if (hitsWall(p, 40)) p = randomFreeSpot();
      f.position = p;
      await world.add(f);
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _applyZoom(size);
  }

  void _applyZoom(Vector2 s) {
    if (s.y > 0) camera.viewfinder.zoom = s.y / viewH;
  }

  // ---- main loop --------------------------------------------------------

  @override
  void update(double dt) {
    super.update(dt);
    if (finished) return;
    elapsed += dt;
    if (endTimer >= 0) {
      endTimer -= dt;
      if (endTimer < 0) {
        _finishMatch(pendingVictory);
        return;
      }
    }
    switch (mode) {
      case GameMode.solo:
        _updateSolo(dt);
        break;
      case GameMode.coinRush:
        _updateCoinRush(dt);
        break;
      case GameMode.zoneControl:
        _updateZone(dt);
        break;
    }
    hudTimer -= dt;
    if (hudTimer <= 0) {
      hudTimer = 0.25;
      _updateHud();
    }
  }

  void _scheduleEnd(bool victory, double delay) {
    if (endTimer >= 0 || finished) return;
    endTimer = delay;
    pendingVictory = victory;
  }

  void _updateSolo(double dt) {
    if (elapsed > 12) zoneRadius = max(130, zoneRadius - 6 * dt);
    int alive = 0;
    for (final f in fighters) {
      if (f.dead) continue;
      alive++;
      if (f.position.distanceTo(zoneCenter) > zoneRadius) {
        f.takeDamage(300 * dt, null);
      }
    }
    if (player.dead) {
      _scheduleEnd(false, 1.0);
    } else if (alive <= 1) {
      _scheduleEnd(true, 1.0);
    }
  }

  void _updateCoinRush(double dt) {
    coinTimer -= dt;
    if (coinTimer <= 0 && coins.length < 28) {
      coinTimer = 0.8;
      _spawnCoin(randomFreeSpot());
    }
    if (elapsed >= timeLimit) {
      Fighter best = fighters.first;
      for (final f in fighters) {
        if (f.carried > best.carried) best = f;
      }
      _scheduleEnd(identical(best, player), 0.8);
    }
  }

  void _updateZone(double dt) {
    int inside0 = 0;
    int inside1 = 0;
    for (final f in fighters) {
      if (f.dead) continue;
      if (f.position.distanceTo(zoneCenter) <= controlRadius) {
        if (f.team == 0) {
          inside0++;
        } else {
          inside1++;
        }
      }
    }
    if (inside0 > 0 && inside1 > 0) {
      controlState = 2;
    } else if (inside0 > 0) {
      controlState = 0;
      teamScore[0] += 2.5 * dt;
    } else if (inside1 > 0) {
      controlState = 1;
      teamScore[1] += 2.5 * dt;
    } else {
      controlState = -1;
    }
    if (teamScore[0] >= zoneTarget || teamScore[1] >= zoneTarget) {
      _scheduleEnd(teamScore[0] >= zoneTarget, 0.8);
    } else if (elapsed >= timeLimit) {
      _scheduleEnd(teamScore[0] > teamScore[1], 0.8);
    }
  }

  void _updateHud() {
    final t = elapsed.floor();
    final time = '${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}';
    switch (mode) {
      case GameMode.solo:
        {
          int alive = 0;
          for (final f in fighters) {
            if (!f.dead) alive++;
          }
          hud.value = 'ALIVE $alive  ·  KOs ${player.kills}  ·  $time';
          break;
        }
      case GameMode.coinRush:
        {
          hud.value =
              'COINS ${player.carried}/$coinTarget  ·  KOs ${player.kills}  ·  $time';
          break;
        }
      case GameMode.zoneControl:
        {
          hud.value =
              'BLUE ${teamScore[0].floor()}  RED ${teamScore[1].floor()}  /${zoneTarget.floor()}  ·  $time';
          break;
        }
    }
  }

  // ---- events -----------------------------------------------------------

  void onFighterDied(Fighter f, Fighter? killer) {
    world.add(BurstEffect(f.position, const Color(0xFFFF3B30), 70));
    final near = f.isPlayer ||
        (killer != null && killer.isPlayer) ||
        f.position.distanceTo(player.position) < 500;
    if (near) SoundEngine.instance.ko(volume: f.isPlayer ? 1.0 : 0.7);
    if (killer != null &&
        killer.isPlayer &&
        killer.kills >= 3 &&
        killer.kills % 3 == 0) {
      SoundEngine.instance.airhorn();
    }
    if (f.isPlayer) {
      playerDead.value = true;
      hapticHeavy();
    }
    if (mode == GameMode.solo) {
      int alive = 0;
      for (final o in fighters) {
        if (!o.dead) alive++;
      }
      f.place = alive + 1;
    } else if (mode == GameMode.coinRush) {
      _dropCoins(f);
    }
  }

  void onFighterRespawned(Fighter f) {
    if (f.isPlayer) playerDead.value = false;
  }

  void onCoinCollected(Fighter f) {
    f.carried++;
    f.totalCoins++;
    if (f.isPlayer) SoundEngine.instance.coin();
    if (f.carried >= coinTarget) _scheduleEnd(f.isPlayer, 0.8);
  }

  void _dropCoins(Fighter f) {
    final n = 2 + f.carried ~/ 2;
    f.carried -= f.carried ~/ 2;
    for (int i = 0; i < n; i++) {
      final a = rng.nextDouble() * 2 * pi;
      final d = 20 + rng.nextDouble() * 50;
      var p = Vector2(f.position.x + cos(a) * d, f.position.y + sin(a) * d);
      if (hitsWall(p, 14)) p = f.position.clone();
      _spawnCoin(p);
    }
  }

  void _spawnCoin(Vector2 p) {
    if (coins.length >= 60) return;
    final c = CoinPickup()..position = p.clone();
    coins.add(c);
    world.add(c);
  }

  void _finishMatch(bool victory) {
    if (finished) return;
    finished = true;

    final rows = <RankRow>[];
    if (mode == GameMode.solo) {
      final alive = fighters.where((f) => !f.dead).toList();
      alive.sort((a, b) => b.hp.compareTo(a.hp));
      for (int i = 0; i < alive.length; i++) {
        alive[i].place = i + 1;
      }
      final sorted = List<Fighter>.from(fighters)
        ..sort((a, b) => a.place.compareTo(b.place));
      for (final f in sorted) {
        rows.add(RankRow(
          name: f.name,
          place: f.place,
          kills: f.kills,
          score: f.kills,
          isPlayer: f.isPlayer,
          team: f.team,
        ));
      }
    } else {
      final sorted = List<Fighter>.from(fighters);
      if (mode == GameMode.coinRush) {
        sorted.sort((a, b) {
          final c = b.carried.compareTo(a.carried);
          return c != 0 ? c : b.kills.compareTo(a.kills);
        });
      } else {
        final winTeam = victory ? player.team : (player.team == 0 ? 1 : 0);
        sorted.sort((a, b) {
          final wa = a.team == winTeam ? 1 : 0;
          final wb = b.team == winTeam ? 1 : 0;
          if (wa != wb) return wb.compareTo(wa);
          return b.kills.compareTo(a.kills);
        });
      }
      for (int i = 0; i < sorted.length; i++) {
        final f = sorted[i];
        rows.add(RankRow(
          name: f.name,
          place: i + 1,
          kills: f.kills,
          score: mode == GameMode.coinRush ? f.carried : f.kills,
          isPlayer: f.isPlayer,
          team: f.team,
        ));
      }
    }

    int place = rows.length;
    for (final r in rows) {
      if (r.isPlayer) place = r.place;
    }

    int coinsReward = player.kills * 5 + (victory ? 40 : 10);
    if (mode == GameMode.coinRush) coinsReward += player.totalCoins;
    if (mode == GameMode.solo) coinsReward += max(0, 6 - place) * 5;
    final xp = 20 + player.kills * 10 + (victory ? 50 : 0);

    save.recordMatch(
      win: victory,
      coins: coinsReward,
      xp: xp,
      kills: player.kills,
    );

    String subtitle;
    if (mode == GameMode.zoneControl) {
      subtitle = victory
          ? 'Your team controlled the zone!'
          : 'The other team took the zone.';
    } else {
      subtitle = 'You placed #$place of ${rows.length}';
    }

    result.value = MatchResult(
      victory: victory,
      title: victory ? 'VICTORY!' : 'DEFEAT',
      subtitle: subtitle,
      scoreLabel: mode == GameMode.coinRush ? 'coins' : '',
      place: place,
      kills: player.kills,
      coins: coinsReward,
      xp: xp,
      ranking: rows,
    );
    if (victory) {
      SoundEngine.instance.win();
    } else {
      SoundEngine.instance.lose();
    }
    pauseEngine();
  }

  // ---- helpers ----------------------------------------------------------

  /// Pushes a circle (center [p], radius [r]) out of every wall.
  void resolveWalls(Vector2 p, double r) {
    for (final w in walls) {
      final cx = p.x.clamp(w.left, w.right).toDouble();
      final cy = p.y.clamp(w.top, w.bottom).toDouble();
      final dx = p.x - cx;
      final dy = p.y - cy;
      final d2 = dx * dx + dy * dy;
      if (d2 >= r * r) continue;
      if (d2 > 0.0001) {
        final d = sqrt(d2);
        p.x = cx + dx / d * r;
        p.y = cy + dy / d * r;
      } else {
        final l = p.x - w.left;
        final rr = w.right - p.x;
        final t = p.y - w.top;
        final b = w.bottom - p.y;
        final m = min(min(l, rr), min(t, b));
        if (m == l) {
          p.x = w.left - r;
        } else if (m == rr) {
          p.x = w.right + r;
        } else if (m == t) {
          p.y = w.top - r;
        } else {
          p.y = w.bottom + r;
        }
      }
    }
  }

  bool hitsWall(Vector2 p, double r) {
    for (final w in walls) {
      final cx = p.x.clamp(w.left, w.right).toDouble();
      final cy = p.y.clamp(w.top, w.bottom).toDouble();
      final dx = p.x - cx;
      final dy = p.y - cy;
      if (dx * dx + dy * dy < r * r) return true;
    }
    return false;
  }

  bool lineClear(Vector2 a, Vector2 b) {
    for (int i = 1; i < 8; i++) {
      final f = i / 8.0;
      final p = Vector2(a.x + (b.x - a.x) * f, a.y + (b.y - a.y) * f);
      if (hitsWall(p, 6)) return false;
    }
    return true;
  }

  Vector2 randomFreeSpot() {
    for (int i = 0; i < 80; i++) {
      final p = Vector2(
        80 + rng.nextDouble() * (worldW - 160),
        80 + rng.nextDouble() * (worldH - 160),
      );
      if (hitsWall(p, 50)) continue;
      return p;
    }
    return Vector2(100, 100);
  }

  /// Picks the free spot (out of a few random ones) farthest from enemies.
  Vector2 safeSpawn(Fighter f) {
    Vector2 best = spawnPoint;
    double bestScore = -1;
    for (int i = 0; i < 14; i++) {
      final p = randomFreeSpot();
      double md = 99999;
      for (final o in fighters) {
        if (identical(o, f) || o.dead || o.team == f.team) continue;
        md = min(md, p.distanceTo(o.position));
      }
      if (md > bestScore) {
        bestScore = md;
        best = p;
      }
    }
    return best;
  }

  Fighter? nearestEnemy(Fighter me, double maxDist, {bool honorGhost = false}) {
    Fighter? best;
    double bestD = maxDist;
    for (final f in fighters) {
      if (f.dead || f.team == me.team) continue;
      final d = me.position.distanceTo(f.position);
      if (honorGhost && f.ghostTimer > 0 && d > 110) continue;
      if (d < bestD) {
        bestD = d;
        best = f;
      }
    }
    return best;
  }

  Vector2? nearestCoin(Vector2 from) {
    Vector2? best;
    double bestD = 99999;
    for (final c in coins) {
      final d = from.distanceTo(c.position);
      if (d < bestD) {
        bestD = d;
        best = c.position;
      }
    }
    return best;
  }

  void haptic() {
    if (save.vibration) HapticFeedback.lightImpact();
  }

  void hapticHeavy() {
    if (save.vibration) HapticFeedback.heavyImpact();
  }
}

// ---------------------------------------------------------------------------
// Fighters
// ---------------------------------------------------------------------------

abstract class Fighter extends PositionComponent
    with HasGameReference<MemeGame> {
  Fighter({required this.def, required this.team, required this.name})
      : super(size: Vector2.all(64), anchor: Anchor.center);

  static const double radius = 20;

  final CharacterDef def;
  final int team;
  final String name;

  bool get isPlayer => false;

  late final double maxHp = def.hp.toDouble();
  late double hp = def.hp.toDouble();
  double damageMult = 1.0;
  double speedMult = 1.0;

  Vector2 facing = Vector2(1, 0);
  double cooldown = 0;
  double attackFlash = 0;
  double hitFlash = 0;
  double t = 0;
  bool moving = false;

  bool dead = false;
  double deathTimer = 0;
  double deadTime = 0;
  double invuln = 0;

  double superCharge = 0;
  double ironTimer = 0;
  double ghostTimer = 0;
  double dashTimer = 0;
  double trailTimer = 0;
  double slowTimer = 0;
  Vector2 dashDir = Vector2(1, 0);
  int chaosLeft = 0;
  double chaosTick = 0;

  int kills = 0;
  int carried = 0;
  int totalCoins = 0;
  int place = 0;

  late final TextPainter _tag = TextPainter(
    text: TextSpan(
      text: name,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w900,
        color: isPlayer ? const Color(0xFFFFD23F) : Colors.white,
        shadows: const [Shadow(color: Colors.black, blurRadius: 3)],
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  /// 1.0 for the player, quieter for nearby bots, 0 when far away.
  double audible() {
    if (isPlayer) return 1.0;
    return position.distanceTo(game.player.position) < 480 ? 0.4 : 0.0;
  }

  void addCharge(double v) {
    superCharge = min(1.0, superCharge + v);
  }

  void takeDamage(double dmg, Fighter? from) {
    if (dead || invuln > 0 || dashTimer > 0) return;
    if (from != null && from.team == team) return;
    final d = dmg * (ironTimer > 0 ? 0.4 : 1.0);
    hp -= d;
    hitFlash = 1;
    if (from != null) from.addCharge(d / 4000.0);
    if (isPlayer && d > 40) {
      game.haptic();
      SoundEngine.instance.hit();
    } else if (from != null && from.isPlayer && d > 40) {
      SoundEngine.instance.hit(volume: 0.6);
    }
    if (hp <= 0) _die(from);
  }

  void _die(Fighter? killer) {
    hp = 0;
    dead = true;
    deathTimer = MemeGame.respawnTime;
    deadTime = 0;
    ironTimer = 0;
    ghostTimer = 0;
    dashTimer = 0;
    chaosLeft = 0;
    if (killer != null && !identical(killer, this)) {
      killer.kills++;
      killer.addCharge(0.15);
    }
    game.onFighterDied(this, killer);
  }

  void _respawn() {
    dead = false;
    hp = maxHp;
    invuln = 2;
    position = game.safeSpawn(this);
    game.onFighterRespawned(this);
  }

  Vector2 superDashDirection() => facing.clone();

  void useSuper() {
    if (dead || superCharge < 1) return;
    superCharge = 0;
    final v = audible();
    if (v > 0) SoundEngine.instance.superCast(def.id, volume: v);
    switch (def.id) {
      case 'chad':
        ironTimer = 5;
        game.world.add(BurstEffect(position, const Color(0xFFFFD23F), 90));
        break;
      case 'clown':
        chaosLeft = 12;
        chaosTick = 0;
        break;
      case 'frog':
        game.world.add(SlimeWave(this));
        break;
      case 'skull':
        ghostTimer = 4.5;
        game.world.add(BurstEffect(position, const Color(0xFFE8E8F0), 70));
        break;
      case 'cat':
        dashTimer = 0.45;
        dashDir = superDashDirection();
        break;
    }
    if (isPlayer) game.hapticHeavy();
  }

  void _chaos(double dt) {
      if (chaosLeft <= 0) return;
    chaosTick -= dt;
    if (chaosTick > 0) return;
    chaosTick = 0.15;
    chaosLeft--;
    final ang = game.rng.nextDouble() * 2 * pi;
    final dist = 60 + game.rng.nextDouble() * 240;
    final target = Vector2(
      (position.x + cos(ang) * dist).clamp(30.0, MemeGame.worldW - 30).toDouble(),
      (position.y + sin(ang) * dist).clamp(30.0, MemeGame.worldH - 30).toDouble(),
    );
    game.world.add(ChaosBomb(this, target));
  }

  /// Shared per-frame logic. Returns true if this fighter can act normally
  /// (alive and not dashing).
  bool tickCommon(double dt) {
    t += dt;
    hitFlash = max(0, hitFlash - dt * 4);
    invuln = max(0, invuln - dt);
    slowTimer = max(0, slowTimer - dt);
    if (dead) {
      deadTime += dt;
      if (game.respawns) {
        deathTimer -= dt;
        if (deathTimer <= 0) _respawn();
      }
      return false;
    }
    cooldown = max(0, cooldown - dt);
    attackFlash = max(0, attackFlash - dt * 5);
    ironTimer = max(0, ironTimer - dt);
    ghostTimer = max(0, ghostTimer - dt);
    _chaos(dt);
    priority = position.y.round();
    if (dashTimer > 0) {
      dashTimer -= dt;
      position.add(dashDir * (def.speed * 3.4 * dt));
      game.resolveWalls(position, radius);
      trailTimer -= dt;
      if (trailTimer <= 0) {
        trailTimer = 0.05;
        game.world.add(BurstEffect(position, def.projectileColor, 18));
      }
      moving = true;
      return false;
    }
    return true;
  }

  void moveInput(Vector2 delta, double dt) {
    final sp = def.speed *
        speedMult *
        (ghostTimer > 0 ? 1.2 : 1.0) *
        (slowTimer > 0 ? 0.5 : 1.0);
    position.add(delta * (sp * dt));
    if (delta.length2 > 0.0001) facing = delta.normalized();
    game.resolveWalls(position, radius);
  }

  void separate() {
    for (final o in game.fighters) {
      if (identical(o, this) || o.dead) continue;
      final d = position.distanceTo(o.position);
      final minD = radius * 1.8;
      if (d < minD && d > 0.01) {
        final push = (position - o.position).normalized() * ((minD - d) * 0.5);
        position.add(push);
      }
    }
    game.resolveWalls(position, radius);
  }

  void shoot(Vector2 dir, {double offset = 0}) {
    cooldown = def.attackCooldown * (slowTimer > 0 ? 1.5 : 1.0);
    attackFlash = 1;
    facing = dir.clone();
    final base = atan2(dir.y, dir.x) + offset;
    for (int i = 0; i < def.shots; i++) {
      final a = def.shots == 1
          ? base
          : base - def.spread / 2 + def.spread * i / (def.shots - 1);
      game.world.add(ProjectileComponent(
        owner: this,
        origin: position + dir * radius,
        angle: a,
      ));
    }
    final v = audible();
    if (v > 0) SoundEngine.instance.shoot(def.id, volume: v);
    if (isPlayer) game.haptic();
  }

  @override
  void render(Canvas canvas) {
    final c = Offset(size.x / 2, size.y / 2);
    if (dead) {
      final p = (deadTime / 0.6).clamp(0.0, 1.0).toDouble();
      if (p >= 1) return;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(p * pi * 2);
      canvas.scale(1 - p);
      paintCharacter(canvas, def, 28, time: t);
      canvas.restore();
      return;
    }

    final mine = isPlayer || team == game.player.team;
    final hidden = ghostTimer > 0 && !mine;
    final ring = isPlayer
        ? const Color(0xFF3DDC84)
        : (mine ? const Color(0xFF3A86FF) : const Color(0xFFFF3B30));
    if (!hidden) {
      canvas.drawOval(
        Rect.fromCenter(center: c.translate(0, 27), width: 52, height: 16),
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    if (invuln > 0 && ((t * 10).floor() % 2 == 0)) {
      _drawBars(canvas, hidden);
      return;
    }
    if (ironTimer > 0) {
      final pulse = 1 + sin(t * 10) * 0.06;
      canvas.drawCircle(c, 38 * pulse, Paint()..color = const Color(0x44FFD23F));
      canvas.drawCircle(
        c,
        38 * pulse,
        Paint()
          ..color = const Color(0xFFFFD23F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    final ghost = ghostTimer > 0;
    if (ghost) {
      canvas.saveLayer(
        Rect.fromLTWH(-30, -30, size.x + 60, size.y + 60),
        Paint()..color = Color(mine ? 0x70FFFFFF : 0x28FFFFFF),
      );
    }
    final skin = isPlayer ? game.save.skinMatrix : null;
    if (skin != null) {
      canvas.saveLayer(
        Rect.fromCenter(center: c, width: 160, height: 170),
        Paint()..colorFilter = ColorFilter.matrix(skin),
      );
    }
    canvas.save();
    canvas.translate(c.dx, c.dy);
    paintCharacter(canvas, def, 28,
        time: t, moving: moving, flipX: facing.x < 0, attack: attackFlash);
    canvas.restore();
    if (skin != null) canvas.restore();
    if (ghost) canvas.restore();
    if (hitFlash > 0) {
      canvas.drawCircle(c, 24,
          Paint()..color = Color.fromARGB((hitFlash * 140).round(), 255, 40, 40));
    }
    if (slowTimer > 0) {
      canvas.drawCircle(
        c,
        32,
        Paint()
          ..color = const Color(0xAA9BE564)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
    _drawBars(canvas, hidden);
  }

  void _drawBars(Canvas canvas, bool hidden) {
    if (hidden) return;
    drawHpBar(canvas, Offset(size.x / 2, -4), 52, hp / maxHp);
    _tag.paint(canvas, Offset(size.x / 2 - _tag.width / 2, -22));
  }
}

class PlayerFighter extends Fighter {
  PlayerFighter({required super.def, required super.team, required super.name});

  @override
  bool get isPlayer => true;

  @override
  void update(double dt) {
    super.update(dt);
    if (!tickCommon(dt)) return;
    final delta = game.joystick.relativeDelta;
    moving = delta.length2 > 0.0004;
    if (moving) moveInput(delta, dt);
    separate();
    if (game.attackHeld && cooldown <= 0) {
      Vector2 dir = facing.clone();
      final target = game.nearestEnemy(this, def.range * 1.1);
      if (target != null) dir = (target.position - position).normalized();
      shoot(dir);
    }
  }
}

class BotFighter extends Fighter {
  BotFighter({
    required super.def,
    required super.team,
    required super.name,
    required this.level,
  }) {
    switch (level) {
      case Difficulty.easy:
        damageMult = 0.55;
        speedMult = 0.8;
        reactTime = 0.5;
        aimJitter = 0.35;
        extraDelay = 0.5;
        break;
      case Difficulty.normal:
        damageMult = 0.8;
        speedMult = 0.95;
        reactTime = 0.3;
        aimJitter = 0.2;
        extraDelay = 0.2;
        break;
      case Difficulty.hard:
        damageMult = 1.0;
        speedMult = 1.05;
        reactTime = 0.15;
        aimJitter = 0.08;
        extraDelay = 0.0;
        break;
    }
  }

  final Difficulty level;
  double reactTime = 0.3;
  double aimJitter = 0.2;
  double extraDelay = 0.2;
  double think = 0.1;
  Vector2 moveDir = Vector2.zero();
  Fighter? target;
  bool los = false;
  bool wantSuper = false;
  double strafeSign = 1;

  static double fleeThreshold(String id) {
    switch (id) {
      case 'chad':
        return 0.15;
      case 'clown':
        return 0.3;
      case 'frog':
        return 0.35;
      case 'skull':
        return 0.4;
      default:
        return 0.25;
    }
  }

  @override
  Vector2 superDashDirection() =>
      moveDir.length2 > 0.01 ? moveDir.normalized() : facing.clone();

  @override
  void update(double dt) {
    super.update(dt);
    if (!tickCommon(dt)) return;

    think -= dt;
    if (think <= 0) {
      think = reactTime * (0.8 + game.rng.nextDouble() * 0.4);
      _decide();
    }
    if (moveDir.length2 > 0.01) {
      moving = true;
      moveInput(moveDir, dt);
    } else {
      moving = false;
    }
    separate();

    final tg = target;
    if (tg != null && !tg.dead && cooldown <= 0 && los) {
      final to = tg.position - position;
      if (to.length <= def.range * 0.95) {
        final offset = (game.rng.nextDouble() - 0.5) * aimJitter * 2;
        shoot(to.normalized(), offset: offset);
        cooldown += extraDelay;
      }
    }
    if (wantSuper && superCharge >= 1) {
      useSuper();
      wantSuper = false;
    }
  }

  Vector2 _steer(Vector2 dir) {
    const angles = [0.0, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0];
    final base = atan2(dir.y, dir.x);
    for (final a in angles) {
      final d = Vector2(cos(base + a), sin(base + a));
      final probe = position + d * 46;
      if (!game.hitsWall(probe, Fighter.radius + 2)) return d;
    }
    return dir.normalized();
  }

  void _decide() {
    final g = game;
    wantSuper = false;

    // Stay inside the shrinking zone (Solo Survival).
    if (g.mode == GameMode.solo &&
        position.distanceTo(g.zoneCenter) > g.zoneRadius - 60) {
      target = g.nearestEnemy(this, def.range, honorGhost: true);
      final t0 = target;
      los = t0 != null && g.lineClear(position, t0.position);
      moveDir = _steer((g.zoneCenter - position).normalized());
      return;
    }

    target = g.nearestEnemy(this, 700, honorGhost: true);
    final tg = target;
    los = tg != null && g.lineClear(position, tg.position);

    double dist = 99999;
    Vector2 toT = Vector2.zero();
    if (tg != null) {
      toT = tg.position - position;
      dist = toT.length;
    }
    final fleeing = tg != null && hp / maxHp < fleeThreshold(def.id);
    if (g.rng.nextDouble() < 0.25) strafeSign = -strafeSign;

    // Use the Super at a sensible moment.
    if (superCharge >= 1 && tg != null) {
      switch (def.id) {
        case 'chad':
          wantSuper = dist < 220;
          break;
        case 'clown':
          wantSuper = dist < 280;
          break;
        case 'frog':
          wantSuper = dist < 200;
          break;
        case 'skull':
          wantSuper = fleeing || (hp / maxHp < 0.5 && dist < 350);
          break;
        case 'cat':
          wantSuper = fleeing || (dist > 260 && dist < 520);
          break;
      }
    }

    Vector2 dir = Vector2.zero();
    Vector2? goal;
    final enemyClose = tg != null && dist < 230;
    if (fleeing) {
      dir = toT.normalized() * -1.0;
    } else {
      if (g.mode == GameMode.coinRush && !enemyClose) {
        goal = g.nearestCoin(position);
      }
      if (g.mode == GameMode.zoneControl &&
          !enemyClose &&
          position.distanceTo(g.zoneCenter) > MemeGame.controlRadius * 0.6) {
        goal = g.zoneCenter;
      }
      if (goal != null) {
        final gv = goal - position;
        if (gv.length > 8) dir = gv.normalized();
      } else if (tg != null) {
        final pref = def.range * 0.65;
        final n = toT.normalized();
        if (dist > pref * 1.2) {
          dir = n;
        } else if (dist < pref * 0.6) {
          dir = n * -1.0;
        } else {
          dir = Vector2(-n.y, n.x) * (0.7 * strafeSign);
        }
      } else {
        final cv = g.spawnPoint - position;
        if (cv.length > 120) dir = cv.normalized() * 0.5;
      }
    }
    moveDir = dir.length2 < 0.0001
        ? Vector2.zero()
        : _steer(dir) * min(1.0, dir.length);
  }
}

// ---------------------------------------------------------------------------
// Projectiles, supers, pickups
// ---------------------------------------------------------------------------

class ProjectileComponent extends PositionComponent
    with HasGameReference<MemeGame> {
  ProjectileComponent({
    required this.owner,
    required Vector2 origin,
    required double angle,
  })  : def = owner.def,
        vel = Vector2(cos(angle), sin(angle)) * owner.def.projectileSpeed,
        super(
          position: origin.clone(),
          size: Vector2.all(owner.def.projectileRadius * 2),
          anchor: Anchor.center,
          priority: 2000,
        );

  final Fighter owner;
  final CharacterDef def;
  final Vector2 vel;
  double traveled = 0;

  @override
  void update(double dt) {
    super.update(dt);
    final step = vel * dt;
    position.add(step);
    traveled += step.length;

    if (game.hitsWall(position, def.projectileRadius)) {
      _explode(null);
      return;
    }
    for (final f in game.fighters) {
      if (f.dead || f.team == owner.team) continue;
      if (position.distanceTo(f.position) <
          Fighter.radius + 4 + def.projectileRadius) {
        _explode(f);
        return;
      }
    }
    if (traveled >= def.range) {
      if (def.splash > 0) {
        _explode(null);
      } else {
        game.world.add(BurstEffect(position, def.projectileColor, 14));
        removeFromParent();
      }
    }
  }

  void _explode(Fighter? hit) {
    final dmg = def.damage * owner.damageMult;
    if (def.splash > 0) {
      for (final f in game.fighters) {
        if (f.dead || f.team == owner.team) continue;
        if (position.distanceTo(f.position) <= def.splash + Fighter.radius) {
          f.takeDamage(dmg, owner);
        }
      }
    } else if (hit != null) {
      hit.takeDamage(dmg, owner);
    }
    game.world.add(BurstEffect(
        position, def.projectileColor, def.splash > 0 ? def.splash : 24));
    removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final c = Offset(size.x / 2, size.y / 2);
    final r = def.projectileRadius;
    final back = Offset(-vel.x, -vel.y) / vel.length * r * 2.2;
    canvas.drawLine(
      c,
      c + back,
      Paint()
        ..color = def.projectileColor.withAlpha(120)
        ..strokeWidth = r * 1.4
        ..strokeCap = StrokeCap.round,
    );
    if (def.splash > 0) {
      canvas.drawCircle(c, r, Paint()..color = const Color(0xFF222222));
      canvas.drawCircle(c.translate(-r * 0.3, -r * 0.3), r * 0.3,
          Paint()..color = const Color(0xFF777777));
      canvas.drawCircle(c.translate(r * 0.6, -r * 0.9), r * 0.25,
          Paint()..color = def.projectileColor);
    } else {
      canvas.drawCircle(c, r, Paint()..color = def.projectileColor);
      canvas.drawCircle(c, r * 0.5, Paint()..color = Colors.white);
    }
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = const Color(0xFF1A1033)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }
}

class SlimeWave extends PositionComponent with HasGameReference<MemeGame> {
  SlimeWave(this.owner)
      : super(position: owner.position.clone(), priority: 1500);

  static const double dur = 0.7;
  static const double maxR = 230;
  final Fighter owner;
  double life = 0;
  final Set<Fighter> hit = <Fighter>{};

  @override
  void update(double dt) {
    super.update(dt);
    life += dt;
    final r = maxR * (life / dur).clamp(0.0, 1.0);
    for (final f in game.fighters) {
      if (f.dead || f.team == owner.team || hit.contains(f)) continue;
      if (position.distanceTo(f.position) <= r + Fighter.radius) {
        hit.add(f);
        f.slowTimer = 4;
        f.takeDamage(300 * owner.damageMult, owner);
      }
    }
    if (life >= dur) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final p = (life / dur).clamp(0.0, 1.0).toDouble();
    final r = maxR * Curves.easeOut.transform(p);
    canvas.drawCircle(Offset.zero, r,
        Paint()..color = Color.fromARGB(((1 - p) * 80).round(), 155, 229, 100));
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..color = Color.fromARGB(((1 - p) * 255).round(), 155, 229, 100)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
  }
}

class ChaosBomb extends PositionComponent with HasGameReference<MemeGame> {
  ChaosBomb(this.owner, Vector2 pos)
      : super(position: pos.clone(), priority: 1400);

  static const double fuse = 0.8;
  static const double blast = 85;
  final Fighter owner;
  double life = 0;

  @override
  void update(double dt) {
    super.update(dt);
    life += dt;
    if (life >= fuse) {
      for (final f in game.fighters) {
        if (f.dead || f.team == owner.team) continue;
        if (position.distanceTo(f.position) <= blast + Fighter.radius) {
          f.takeDamage(700 * owner.damageMult, owner);
        }
      }
      game.world.add(BurstEffect(position, const Color(0xFFFF4D8D), blast));
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final p = (life / fuse).clamp(0.0, 1.0).toDouble();
    canvas.drawCircle(Offset.zero, blast,
        Paint()..color = Color.fromARGB((40 + p * 60).round(), 255, 60, 100));
    canvas.drawCircle(
      Offset.zero,
      blast * p,
      Paint()
        ..color = const Color(0xFFFF4D8D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(Offset.zero, 8, Paint()..color = const Color(0xFF222222));
    canvas.drawCircle(
        const Offset(5, -8), 3, Paint()..color = const Color(0xFFFFD23F));
  }
}

class CoinPickup extends PositionComponent with HasGameReference<MemeGame> {
  CoinPickup() : super(size: Vector2.all(24), anchor: Anchor.center, priority: 50);

  double t = 0;
  late final double phase = game.rng.nextDouble() * 6;

  @override
  void update(double dt) {
    super.update(dt);
    t += dt;
    for (final f in game.fighters) {
      if (f.dead) continue;
      if (f.position.distanceTo(position) < 28) {
        game.coins.remove(this);
        game.onCoinCollected(f);
        game.world.add(BurstEffect(position, const Color(0xFFFFD23F), 20));
        removeFromParent();
        return;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    final bob = sin(t * 4 + phase) * 2;
    final c = Offset(12, 12 + bob);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(12, 21), width: 14, height: 5),
      Paint()..color = const Color(0x44000000),
    );
    canvas.drawCircle(c, 9, Paint()..color = const Color(0xFFFFC300));
    canvas.drawCircle(c, 6, Paint()..color = const Color(0xFFFFE066));
    canvas.drawCircle(
      c,
      9,
      Paint()
        ..color = const Color(0xFF8A5A00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(c.translate(-2, -2), 2, Paint()..color = Colors.white);
  }
}

class ShrinkZoneComponent extends PositionComponent
    with HasGameReference<MemeGame> {
  ShrinkZoneComponent() : super(priority: 4000);

  @override
  void render(Canvas canvas) {
    final c = Offset(game.zoneCenter.x, game.zoneCenter.y);
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(const Rect.fromLTWH(-3000, -3000, 7400, 6800))
      ..addOval(Rect.fromCircle(center: c, radius: game.zoneRadius));
    canvas.drawPath(path, Paint()..color = const Color(0x55FF1744));
    canvas.drawCircle(
      c,
      game.zoneRadius,
      Paint()
        ..color = const Color(0xFFFF5252)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }
}

class ControlZoneComponent extends PositionComponent
    with HasGameReference<MemeGame> {
  ControlZoneComponent() : super(priority: -90);

  @override
  void render(Canvas canvas) {
    final c = Offset(game.zoneCenter.x, game.zoneCenter.y);
    Color col;
    switch (game.controlState) {
      case 0:
        col = const Color(0xFF3A86FF);
        break;
      case 1:
        col = const Color(0xFFFF3B30);
        break;
      case 2:
        col = const Color(0xFFB5179E);
        break;
      default:
        col = Colors.white;
    }
    canvas.drawCircle(
        c, MemeGame.controlRadius, Paint()..color = col.withAlpha(70));
    canvas.drawCircle(
      c,
      MemeGame.controlRadius,
      Paint()
        ..color = col
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
  }
}

// ---------------------------------------------------------------------------
// Arena, effects and HUD buttons
// ---------------------------------------------------------------------------

class ArenaComponent extends PositionComponent {
  ArenaComponent(this.arena, this.walls)
      : super(
          size: Vector2(kWorldW, kWorldH),
          priority: -100,
        ) {
            final r = Random(arena.id.hashCode);
    for (int i = 0; i < 70; i++) {
      _decor.add(Offset(r.nextDouble() * kWorldW, r.nextDouble() * kWorldH));
      _decorSize.add(r.nextDouble());
    }
  }

  final ArenaDef arena;
  final List<Rect> walls;
  final List<Offset> _decor = <Offset>[];
  final List<double> _decorSize = <double>[];

  @override
  void render(Canvas canvas) {
    const tile = 100.0;
    final a = Paint()..color = arena.floorA;
    final b = Paint()..color = arena.floorB;
    for (int y = 0; y < kWorldH / tile; y++) {
      for (int x = 0; x < kWorldW / tile; x++) {
        canvas.drawRect(Rect.fromLTWH(x * tile, y * tile, tile, tile),
            (x + y) % 2 == 0 ? a : b);
      }
    }

    const confetti = [
      Color(0xFFFFD23F),
      Color(0xFF3DDC84),
      Color(0xFF3A86FF),
      Color(0xFFFF9F1C),
    ];
    const flowers = [
      Color(0xFFFF8FA3),
      Color(0xFFFFE066),
      Color(0xFFFFFFFF),
    ];
    for (int i = 0; i < _decor.length; i++) {
      final o = _decor[i];
      final s = _decorSize[i];
      if (arena.id == 'park') {
        canvas.drawCircle(o, 3 + s * 3, Paint()..color = flowers[i % 3]);
      } else if (arena.id == 'factory') {
        canvas.drawOval(
          Rect.fromCenter(center: o, width: 30 + s * 40, height: 14 + s * 16),
          Paint()..color = const Color(0x4400FF66),
        );
      } else {
        canvas.save();
        canvas.translate(o.dx, o.dy);
        canvas.rotate(s * pi);
        canvas.drawRect(const Rect.fromLTWH(-5, -2, 10, 4),
            Paint()..color = confetti[i % 4]);
        canvas.restore();
      }
    }

    final shadow = Paint()..color = const Color(0x33000000);
    final top = Paint()..color = arena.wallTop;
    final side = Paint()..color = arena.wallSide;
    final edge = Paint()
      ..color = arena.wallEdge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (final w in walls) {
      canvas.drawRect(w.shift(const Offset(6, 8)), shadow);
      canvas.drawRect(w, side);
      final inner = Rect.fromLTWH(w.left, w.top, w.width, max(0, w.height - 10));
      canvas.drawRect(inner, top);
      canvas.drawRect(w, edge);
    }
  }
}

class BurstEffect extends PositionComponent {
  BurstEffect(Vector2 pos, this.color, this.maxR)
      : super(position: pos.clone(), priority: 3000);

  final Color color;
  final double maxR;
  double life = 0;
  static const double dur = 0.35;

  @override
  void update(double dt) {
    super.update(dt);
    life += dt;
    if (life >= dur) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final p = (life / dur).clamp(0.0, 1.0).toDouble();
    final r = maxR * Curves.easeOut.transform(p);
    final a = 1 - p;
    canvas.drawCircle(
        Offset.zero, r, Paint()..color = color.withAlpha((a * 90).round()));
    canvas.drawCircle(
      Offset.zero,
      r,
      Paint()
        ..color = color.withAlpha((a * 255).round())
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    for (int i = 0; i < 8; i++) {
      final ang = i * pi / 4;
      final d = maxR * 1.2 * p;
      canvas.drawCircle(
        Offset(cos(ang) * d, sin(ang) * d),
        3.5 * a + 0.5,
        Paint()..color = color.withAlpha((a * 255).round()),
      );
    }
  }
}

class RoundButton extends PositionComponent {
  RoundButton({required this.color, this.pressed = false})
      : super(size: Vector2.all(96));

  final Color color;
  final bool pressed;

  @override
  void render(Canvas canvas) {
    final c = Offset(size.x / 2, size.y / 2);
    final r = size.x / 2 - 4;
    canvas.drawCircle(c.translate(0, 5), r, Paint()..color = const Color(0xFF1A1033));
    canvas.drawCircle(c.translate(0, pressed ? 3 : 0), r, Paint()..color = color);
    final cc = c.translate(0, pressed ? 3 : 0);
    canvas.drawCircle(
      cc,
      r,
      Paint()
        ..color = const Color(0xFF1A1033)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(cc, 20, p);
    canvas.drawLine(cc.translate(-32, 0), cc.translate(-12, 0), p);
    canvas.drawLine(cc.translate(12, 0), cc.translate(32, 0), p);
    canvas.drawLine(cc.translate(0, -32), cc.translate(0, -12), p);
    canvas.drawLine(cc.translate(0, 12), cc.translate(0, 32), p);
  }
}

class SuperButtonGraphic extends PositionComponent
    with HasGameReference<MemeGame> {
  SuperButtonGraphic({this.pressed = false}) : super(size: Vector2.all(76));

  final bool pressed;
  double t = 0;

  @override
  void update(double dt) {
    super.update(dt);
    t += dt;
  }

  @override
  void render(Canvas canvas) {
    final charge = game.player.superCharge;
    final ready = charge >= 1;
    final c = Offset(size.x / 2, size.y / 2 + (pressed ? 3 : 0));
    final r = size.x / 2 - 5;
    final pulse = ready ? 1 + sin(t * 8) * 0.05 : 1.0;

    canvas.drawCircle(
        c.translate(0, 4), r * pulse, Paint()..color = const Color(0xFF1A1033));
    canvas.drawCircle(
      c,
      r * pulse,
      Paint()..color = ready ? const Color(0xFFFFB703) : const Color(0xFF4A3B7A),
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r - 3),
      -pi / 2,
      2 * pi * charge,
      false,
      Paint()
        ..color = const Color(0xFFFFD23F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      c,
      r * pulse,
      Paint()
        ..color = const Color(0xFF1A1033)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    final star = Path();
    for (int i = 0; i < 10; i++) {
      final rad = i.isEven ? 20.0 : 9.0;
      final ang = -pi / 2 + i * pi / 5;
      final pt = Offset(c.dx + cos(ang) * rad, c.dy + sin(ang) * rad);
      if (i == 0) {
        star.moveTo(pt.dx, pt.dy);
      } else {
        star.lineTo(pt.dx, pt.dy);
      }
    }
    star.close();
    canvas.drawPath(
      star,
      Paint()..color = ready ? Colors.white : const Color(0x88FFFFFF),
    );
  }
}