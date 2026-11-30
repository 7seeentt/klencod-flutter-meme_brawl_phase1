import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame/input.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/save_manager.dart';
import '../data/characters.dart';
import 'character_painter.dart';

/// Training arena: move with the joystick, hold the attack button to fire.
/// Auto-aims at the nearest target dummy; otherwise fires where you face.
class MemeGame extends FlameGame {
  MemeGame({required this.save});

  final SaveManager save;

  static const double worldW = 1400;
  static const double worldH = 800;
  static const double viewH = 450;

  final Random rng = Random();
  final List<Rect> walls = [];
  final List<DummyComponent> dummies = [];
  final ValueNotifier<int> kills = ValueNotifier<int>(0);
  final ValueNotifier<int> coinsEarned = ValueNotifier<int>(0);

  late final JoystickComponent joystick;
  late final PlayerComponent player;
  bool attackHeld = false;

  @override
  Color backgroundColor() => const Color(0xFF14102B);

  @override
  Future<void> onLoad() async {
    walls.addAll(_buildWalls());
    await world.add(ArenaComponent(walls));

    player = PlayerComponent(def: charById(save.selectedId))
      ..position = Vector2(worldW / 2, worldH / 2);
    await world.add(player);

    for (int i = 0; i < 5; i++) {
      final d = DummyComponent()..position = randomFreeSpot();
      dummies.add(d);
      await world.add(d);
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
    await camera.viewport.addAll([joystick, attackButton]);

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

  List<Rect> _buildWalls() => const [
        // outer border
        Rect.fromLTWH(-40, -40, worldW + 80, 40),
        Rect.fromLTWH(-40, worldH, worldW + 80, 40),
        Rect.fromLTWH(-40, 0, 40, worldH),
        Rect.fromLTWH(worldW, 0, 40, worldH),
        // obstacles
        Rect.fromLTWH(300, 200, 120, 60),
        Rect.fromLTWH(980, 540, 120, 60),
        Rect.fromLTWH(620, 100, 160, 50),
        Rect.fromLTWH(620, 650, 160, 50),
        Rect.fromLTWH(200, 560, 60, 160),
        Rect.fromLTWH(1140, 120, 60, 160),
      ];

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

  Vector2 randomFreeSpot() {
    for (int i = 0; i < 60; i++) {
      final p = Vector2(
        80 + rng.nextDouble() * (worldW - 160),
        80 + rng.nextDouble() * (worldH - 160),
      );
      if (hitsWall(p, 50)) continue;
      return p;
    }
    return Vector2(worldW / 2 + 300, worldH / 2);
  }

  DummyComponent? nearestDummy(Vector2 from, double maxDist) {
    DummyComponent? best;
    double bestD = maxDist;
    for (final d in dummies) {
      if (!d.alive) continue;
      final dist = from.distanceTo(d.position);
      if (dist < bestD) {
        bestD = dist;
        best = d;
      }
    }
    return best;
  }

  void haptic() {
    if (save.vibration) HapticFeedback.lightImpact();
  }

  void onDummyKilled(Vector2 at) {
    kills.value++;
    coinsEarned.value += 5;
    save.addRewards(coins: 5, xp: 10, kills: 1);
    save.recordBestKills(kills.value);
    world.add(BurstEffect(at, const Color(0xFFFFD23F), 60));
    if (save.vibration) HapticFeedback.mediumImpact();
  }
}

// ---------------------------------------------------------------------------

class ArenaComponent extends PositionComponent {
  ArenaComponent(this.walls)
      : super(
          size: Vector2(MemeGame.worldW, MemeGame.worldH),
          priority: -100,
        );

  final List<Rect> walls;

  @override
  void render(Canvas canvas) {
    const tile = 100.0;
    final a = Paint()..color = const Color(0xFF4FA85A);
    final b = Paint()..color = const Color(0xFF47A053);
    for (int y = 0; y < MemeGame.worldH / tile; y++) {
      for (int x = 0; x < MemeGame.worldW / tile; x++) {
        canvas.drawRect(
            Rect.fromLTWH(x * tile, y * tile, tile, tile), (x + y) % 2 == 0 ? a : b);
      }
    }
    final shadow = Paint()..color = const Color(0x33000000);
    final top = Paint()..color = const Color(0xFFB07A4B);
    final side = Paint()..color = const Color(0xFF7A4E2D);
    final edge = Paint()
      ..color = const Color(0xFF3B2414)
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

  final CharacterDef def;
  late double hp = def.hp.toDouble();
  Vector2 facing = Vector2(1, 0);
  double cooldown = 0;
  double attackFlash = 0;
  double t = 0;
  bool moving = false;

  @override
  void update(double dt) {
    super.update(dt);
    t += dt;
    cooldown = max(0, cooldown - dt);
    attackFlash = max(0, attackFlash - dt * 5);

    final delta = game.joystick.relativeDelta;
    moving = delta.length2 > 0.0004;
    if (moving) {
      position.add(delta * (def.speed * dt));
      facing = delta.normalized();
      game.resolveWalls(position, radius);
    }
    priority = position.y.round();

    if (game.attackHeld && cooldown <= 0) _attack();
  }

  void _attack() {
    cooldown = def.attackCooldown;
    attackFlash = 1;
    Vector2 dir = facing.clone();
    final target = game.nearestDummy(position, def.range * 1.1);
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
    canvas.save();
    canvas.translate(size.x / 2, size.y / 2);
    paintCharacter(canvas, def, 28,
        time: t, moving: moving, flipX: facing.x < 0, attack: attackFlash);
    canvas.restore();
    drawHpBar(canvas, Offset(size.x / 2, -4), 52, hp / def.hp);
  }
}

// ---------------------------------------------------------------------------

class DummyComponent extends PositionComponent with HasGameReference<MemeGame> {
  DummyComponent() : super(size: Vector2.all(64), anchor: Anchor.center);

  static const double maxHp = 3000;
  final double radius = 24;
  double hp = maxHp;
  bool alive = true;
  double respawn = 0;
  double flash = 0;
  double t = 0;

  void takeDamage(int dmg) {
    if (!alive) return;
    hp -= dmg;
    flash = 1;
    if (hp <= 0) {
      alive = false;
      respawn = 3;
      game.onDummyKilled(position);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    t += dt;
    flash = max(0, flash - dt * 6);
    priority = position.y.round();
    if (!alive) {
      respawn -= dt;
      if (respawn <= 0) {
        position = game.randomFreeSpot();
        hp = maxHp;
        alive = true;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    if (!alive) return;
    final c = Offset(size.x / 2, size.y / 2);
    final wob = sin(t * 3) * 1.5;
    canvas.drawOval(
      Rect.fromCenter(center: c.translate(0, 26), width: 46, height: 12),
      Paint()..color = const Color(0x44000000),
    );
    canvas.drawRect(Rect.fromCenter(center: c.translate(0, 18), width: 8, height: 24),
        Paint()..color = const Color(0xFF6B4423));
    final body = c.translate(wob, -4);
    canvas.drawCircle(body, radius, Paint()..color = const Color(0xFFE9D8A6));
    canvas.drawCircle(body, radius * 0.75, Paint()..color = const Color(0xFFE63946));
    canvas.drawCircle(body, radius * 0.5, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(body, radius * 0.25, Paint()..color = const Color(0xFFE63946));
    canvas.drawCircle(
      body,
      radius,
      Paint()
        ..color = const Color(0xFF3B2414)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    if (flash > 0) {
      canvas.drawCircle(body, radius,
          Paint()..color = Colors.white.withAlpha((flash * 200).round()));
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
  double t = 0;

  @override
  void update(double dt) {
    super.update(dt);
    t += dt;
    final step = vel * dt;
    position.add(step);
    traveled += step.length;

    if (game.hitsWall(position, def.projectileRadius)) {
      _explode(null);
      return;
    }
    for (final d in game.dummies) {
      if (d.alive &&
          position.distanceTo(d.position) < d.radius + def.projectileRadius) {
        _explode(d);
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

  void _explode(DummyComponent? hit) {
    if (def.splash > 0) {
      for (final d in game.dummies) {
        if (d.alive && position.distanceTo(d.position) <= def.splash + d.radius) {
          d.takeDamage(def.damage);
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
    // trail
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
    canvas.drawCircle(Offset.zero, r,
        Paint()..color = color.withAlpha((a * 90).round()));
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
    canvas.drawCircle(c.translate(0, 5), r,
        Paint()..color = const Color(0xFF1A1033));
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
