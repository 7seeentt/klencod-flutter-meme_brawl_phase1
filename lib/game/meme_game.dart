import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame/input.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/save_manager.dart';
import '../data/arenas.dart';
import '../data/characters.dart';
import 'character_painter.dart';

/// Arena fight: you vs sparring bots that chase and shoot back.
/// Attack button = fire (auto-aim). Super button = character ability.
class MemeGame extends FlameGame {
  MemeGame({required this.save, required this.arena});

  final SaveManager save;
  final ArenaDef arena;

  static const double worldW = kWorldW;
  static const double worldH = kWorldH;
  static const double viewH = 450;
  static const int enemyCount = 4;

  final Random rng = Random();
  final List<Rect> walls = [];
  final List<EnemyBot> enemies = [];
  final ValueNotifier<int> kills = ValueNotifier<int>(0);
  final ValueNotifier<int> coinsEarned = ValueNotifier<int>(0);
  final ValueNotifier<bool> playerDead = ValueNotifier<bool>(false);

  late final JoystickComponent joystick;
  late final PlayerComponent player;
  bool attackHeld = false;

  Vector2 get spawnPoint => Vector2(worldW / 2, worldH / 2);

  @override
  Color backgroundColor() => arena.background;

  @override
  Future<void> onLoad() async {
    walls.addAll(const [
      Rect.fromLTWH(-40, -40, worldW + 80, 40),
      Rect.fromLTWH(-40, worldH, worldW + 80, 40),
      Rect.fromLTWH(-40, 0, 40, worldH),
      Rect.fromLTWH(worldW, 0, 40, worldH),
    ]);
    walls.addAll(arena.obstacles);
    await world.add(ArenaComponent(arena, walls));

    player = PlayerComponent(def: charById(save.selectedId))
      ..position = spawnPoint;
    await world.add(player);

    for (int i = 0; i < enemyCount; i++) {
      final e = EnemyBot(def: kCharacters[rng.nextInt(kCharacters.length)])
        ..position = randomFreeSpot(awayFromPlayer: 300);
      enemies.add(e);
      await world.add(e);
    }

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
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _applyZoom(size);
  }

  void _applyZoom(Vector2 s) {
    if (s.y > 0) camera.viewfinder.zoom = s.y / viewH;
  }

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

  Vector2 randomFreeSpot({double awayFromPlayer = 0}) {
    for (int i = 0; i < 80; i++) {
      final p = Vector2(
        80 + rng.nextDouble() * (worldW - 160),
        80 + rng.nextDouble() * (worldH - 160),
      );
      if (hitsWall(p, 50)) continue;
      if (awayFromPlayer > 0 && p.distanceTo(player.position) < awayFromPlayer) {
        continue;
      }
      return p;
    }
    return Vector2(100, 100);
  }

  EnemyBot? nearestEnemy(Vector2 from, double maxDist) {
    EnemyBot? best;
    double bestD = maxDist;
    for (final e in enemies) {
      if (!e.alive) continue;
      final dist = from.distanceTo(e.position);
      if (dist < bestD) {
        bestD = dist;
        best = e;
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

  void onEnemyKilled(Vector2 at) {
    kills.value++;
    coinsEarned.value += 5;
    save.addRewards(coins: 5, xp: 10, kills: 1);
    save.recordBestKills(kills.value);
    player.addCharge(0.15);
    world.add(BurstEffect(at, const Color(0xFFFFD23F), 60));
    if (save.vibration) HapticFeedback.mediumImpact();
  }
}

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

    // decoration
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

// ---------------------------------------------------------------------------

class PlayerComponent extends PositionComponent with HasGameReference<MemeGame> {
  PlayerComponent({required this.def})
      : super(size: Vector2.all(64), anchor: Anchor.center);

  static const double radius = 20;
  static const double respawnTime = 3;

  final CharacterDef def;
  late final double maxHp = def.hp.toDouble();
  late double hp = def.hp.toDouble();
  Vector2 facing = Vector2(1, 0);
  double cooldown = 0;
  double attackFlash = 0;
  double hitFlash = 0;
  double t = 0;
  bool moving = false;

  bool dead = false;
  double deathTimer = 0;
  double invuln = 0;

  double superCharge = 0;
  double ironTimer = 0;
  double ghostTimer = 0;
  double dashTimer = 0;
  double trailTimer = 0;
  Vector2 dashDir = Vector2(1, 0);
  int chaosLeft = 0;
  double chaosTick = 0;

  void addCharge(double v) {
    superCharge = min(1.0, superCharge + v);
  }

  void takeDamage(double dmg) {
    if (dead || invuln > 0 || dashTimer > 0) return;
    final d = dmg * (ironTimer > 0 ? 0.4 : 1.0);
    hp -= d;
    hitFlash = 1;
    game.haptic();
    if (hp <= 0) _die();
  }

  void _die() {
    hp = 0;
    dead = true;
    deathTimer = respawnTime;
    ironTimer = 0;
    ghostTimer = 0;
    dashTimer = 0;
    chaosLeft = 0;
    game.playerDead.value = true;
    game.world.add(BurstEffect(position, const Color(0xFFFF3B30), 70));
    game.hapticHeavy();
  }

  void _respawn() {
    dead = false;
    hp = maxHp;
    invuln = 2;
    position = game.spawnPoint;
    game.playerDead.value = false;
  }

  void useSuper() {
    if (dead || superCharge < 1) return;
    superCharge = 0;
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
        game.world.add(SlimeWave(position));
        break;
      case 'skull':
        ghostTimer = 4.5;
        game.world.add(BurstEffect(position, const Color(0xFFE8E8F0), 70));
        break;
      case 'cat':
        dashTimer = 0.45;
        dashDir = facing.clone();
        break;
    }
    game.hapticHeavy();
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
    game.world.add(ChaosBomb(target));
  }

  @override
  void update(double dt) {
    super.update(dt);
    t += dt;
    hitFlash = max(0, hitFlash - dt * 4);
    invuln = max(0, invuln - dt);

    if (dead) {
      deathTimer -= dt;
      if (deathTimer <= 0) _respawn();
      return;
    }

    cooldown = max(0, cooldown - dt);
    attackFlash = max(0, attackFlash - dt * 5);
    ironTimer = max(0, ironTimer - dt);
    ghostTimer = max(0, ghostTimer - dt);
    _chaos(dt);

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
    } else {
      final delta = game.joystick.relativeDelta;
      moving = delta.length2 > 0.0004;
      if (moving) {
        final sp = def.speed * (ghostTimer > 0 ? 1.2 : 1.0);
        position.add(delta * (sp * dt));
        facing = delta.normalized();
        game.resolveWalls(position, radius);
      }
    }
    priority = position.y.round();

    if (dashTimer <= 0 && game.attackHeld && cooldown <= 0) _attack();
  }

  void _attack() {
    cooldown = def.attackCooldown;
    attackFlash = 1;
    Vector2 dir = facing.clone();
    final target = game.nearestEnemy(position, def.range * 1.1);
    if (target != null) {
      dir = (target.position - position).normalized();
      facing = dir.clone();
    }
    final base = atan2(dir.y, dir.x);
    for (int i = 0; i < def.shots; i++) {
      final a = def.shots == 1
          ? base
          : base - def.spread / 2 + def.spread * i / (def.shots - 1);
      game.world.add(ProjectileComponent(
        origin: position + dir * radius,
        angle: a,
        def: def,
      ));
    }
    game.haptic();
  }

  @override
  void render(Canvas canvas) {
    final c = Offset(size.x / 2, size.y / 2);
    if (dead) {
      final p = ((respawnTime - deathTimer) / 0.6).clamp(0.0, 1.0).toDouble();
      if (p >= 1) return;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(p * pi * 2);
      canvas.scale(1 - p);
      paintCharacter(canvas, def, 28, time: t);
      canvas.restore();
      return;
    }
    if (invuln > 0 && ((t * 10).floor() % 2 == 0)) {
      drawHpBar(canvas, Offset(size.x / 2, -4), 52, hp / maxHp);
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
        Paint()..color = const Color(0x70FFFFFF),
      );
    }
    canvas.save();
    canvas.translate(c.dx, c.dy);
    paintCharacter(canvas, def, 28,
        time: t, moving: moving, flipX: facing.x < 0, attack: attackFlash);
    canvas.restore();
    if (ghost) canvas.restore();
    if (hitFlash > 0) {
      canvas.drawCircle(c, 24,
          Paint()..color = Color.fromARGB((hitFlash * 140).round(), 255, 40, 40));
    }
    drawHpBar(canvas, Offset(size.x / 2, -4), 52, hp / maxHp);
  }
}

// ---------------------------------------------------------------------------

class EnemyBot extends PositionComponent with HasGameReference<MemeGame> {
  EnemyBot({required this.def})
      : super(size: Vector2.all(64), anchor: Anchor.center);

  static const double maxHp = 3000;
  final CharacterDef def;
  final double radius = 24;
  double hp = maxHp;
  bool alive = true;
  double respawn = 0;
  double flash = 0;
  double t = 0;
  double slowTimer = 0;
  late double fireTimer = 1.0 + game.rng.nextDouble() * 1.5;
  double strafeTimer = 0;
  double strafeSign = 1;
  bool moving = false;
  bool faceLeft = false;

  void takeDamage(int dmg) {
    if (!alive) return;
    hp -= dmg;
    flash = 1;
    game.player.addCharge(dmg / 4000.0);
    if (hp <= 0) {
      alive = false;
      respawn = 3;
      game.onEnemyKilled(position);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    t += dt;
    flash = max(0, flash - dt * 6);
    slowTimer = max(0, slowTimer - dt);
    priority = position.y.round();

    if (!alive) {
      respawn -= dt;
      if (respawn <= 0) {
        position = game.randomFreeSpot(awayFromPlayer: 300);
        hp = maxHp;
        alive = true;
        fireTimer = 1.5;
      }
      return;
    }

    final p = game.player;
    moving = false;
    if (p.dead) return;

    final slow = slowTimer > 0 ? 0.5 : 1.0;
    final to = p.position - position;
    final dist = to.length;
    if (dist < 0.01) return;
    final dir = to.normalized();
    faceLeft = dir.x < 0;

    strafeTimer -= dt;
    if (strafeTimer <= 0) {
      strafeTimer = 1.5 + game.rng.nextDouble() * 1.5;
      strafeSign = game.rng.nextBool() ? 1 : -1;
    }

    final move = Vector2.zero();
    const speed = 75.0;
    if (dist > 260) {
      move.add(dir * speed);
    } else if (dist < 150) {
      move.add(dir * (-speed * 0.8));
    } else {
      move.add(Vector2(-dir.y, dir.x) * (speed * 0.6 * strafeSign));
    }
    moving = true;
    position.add(move * (slow * dt));
    game.resolveWalls(position, radius);

    fireTimer -= dt * slow;
    final canSee = p.ghostTimer <= 0 && dist < 420;
    if (fireTimer <= 0 && canSee) {
      fireTimer = 2.2 + game.rng.nextDouble() * 0.8;
      final ang = atan2(to.y, to.x) + (game.rng.nextDouble() - 0.5) * 0.25;
      game.world.add(EnemyProjectile(
        origin: position + dir * radius,
        angle: ang,
        color: def.projectileColor,
      ));
    }
  }

  @override
  void render(Canvas canvas) {
    if (!alive) return;
    final c = Offset(size.x / 2, size.y / 2);
    canvas.drawOval(
      Rect.fromCenter(center: c.translate(0, 27), width: 50, height: 16),
      Paint()
        ..color = const Color(0xFFFF3B30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.save();
    canvas.translate(c.dx, c.dy);
    paintCharacter(canvas, def, 26, time: t, moving: moving, flipX: faceLeft);
    canvas.restore();
    if (flash > 0) {
      canvas.drawCircle(c, 24,
          Paint()..color = Colors.white.withAlpha((flash * 160).round()));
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
    drawHpBar(canvas, Offset(size.x / 2, -2), 48, hp / maxHp);
  }
}

// ---------------------------------------------------------------------------

class ProjectileComponent extends PositionComponent
    with HasGameReference<MemeGame> {
  ProjectileComponent({
    required Vector2 origin,
    required double angle,
    required this.def,
  })  : vel = Vector2(cos(angle), sin(angle)) * def.projectileSpeed,
        super(
          position: origin.clone(),
          size: Vector2.all(def.projectileRadius * 2),
          anchor: Anchor.center,
          priority: 2000,
        );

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
    for (final e in game.enemies) {
      if (e.alive &&
          position.distanceTo(e.position) < e.radius + def.projectileRadius) {
        _explode(e);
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

  void _explode(EnemyBot? hit) {
    if (def.splash > 0) {
      for (final e in game.enemies) {
        if (e.alive && position.distanceTo(e.position) <= def.splash + e.radius) {
          e.takeDamage(def.damage);
        }
      }
    } else if (hit != null) {
      hit.takeDamage(def.damage);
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

// ---------------------------------------------------------------------------

class EnemyProjectile extends PositionComponent
    with HasGameReference<MemeGame> {
  EnemyProjectile({
    required Vector2 origin,
    required double angle,
    required this.color,
  })  : vel = Vector2(cos(angle), sin(angle)) * 300,
        super(
          position: origin.clone(),
          size: Vector2.all(14),
          anchor: Anchor.center,
          priority: 1900,
        );

  static const double r = 7;
  static const double damage = 250;
  final Color color;
  final Vector2 vel;
  double traveled = 0;

  @override
  void update(double dt) {
    super.update(dt);
    final step = vel * dt;
    position.add(step);
    traveled += step.length;

    if (game.hitsWall(position, r) || traveled > 520) {
      game.world.add(BurstEffect(position, color, 14));
      removeFromParent();
      return;
    }
    final p = game.player;
    if (!p.dead && position.distanceTo(p.position) < PlayerComponent.radius + r) {
      p.takeDamage(damage);
      game.world.add(BurstEffect(position, const Color(0xFFFF3B30), 24));
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final c = Offset(size.x / 2, size.y / 2);
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFFF3B30));
    canvas.drawCircle(c, r * 0.55, Paint()..color = color);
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

// ---------------------------------------------------------------------------

class SlimeWave extends PositionComponent with HasGameReference<MemeGame> {
  SlimeWave(Vector2 pos) : super(position: pos.clone(), priority: 1500);

  static const double dur = 0.7;
  static const double maxR = 230;
  double life = 0;
  final Set<EnemyBot> hit = <EnemyBot>{};

  @override
  void update(double dt) {
    super.update(dt);
    life += dt;
    final r = maxR * (life / dur).clamp(0.0, 1.0);
    for (final e in game.enemies) {
      if (e.alive && !hit.contains(e) && position.distanceTo(e.position) <= r + e.radius) {
        hit.add(e);
        e.slowTimer = 4;
        e.takeDamage(300);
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

// ---------------------------------------------------------------------------

class ChaosBomb extends PositionComponent with HasGameReference<MemeGame> {
  ChaosBomb(Vector2 pos) : super(position: pos.clone(), priority: 1400);

  static const double fuse = 0.8;
  static const double blast = 85;
  double life = 0;

  @override
  void update(double dt) {
    super.update(dt);
    life += dt;
    if (life >= fuse) {
      for (final e in game.enemies) {
        if (e.alive && position.distanceTo(e.position) <= blast + e.radius) {
          e.takeDamage(700);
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
    canvas.drawCircle(const Offset(5, -8), 3, Paint()..color = const Color(0xFFFFD23F));
  }
}

// ---------------------------------------------------------------------------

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

// ---------------------------------------------------------------------------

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

/// Super button: fills up as you deal damage; glows when ready.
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

    canvas.drawCircle(c.translate(0, 4), r * pulse, Paint()..color = const Color(0xFF1A1033));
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