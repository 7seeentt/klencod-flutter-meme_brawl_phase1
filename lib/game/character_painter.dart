import 'dart:math';

import 'package:flutter/material.dart';

import '../data/characters.dart';

Paint _fill(int argb) => Paint()..color = Color(argb);

Paint _stroke(int argb, double w) => Paint()
  ..color = Color(argb)
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round;

RRect _rr(double l, double t, double w, double h, double r) =>
    RRect.fromRectAndRadius(Rect.fromLTWH(l, t, w, h), Radius.circular(r));

Rect _oval(double cx, double cy, double w, double h) =>
    Rect.fromCenter(center: Offset(cx, cy), width: w, height: h);

/// Draws a character centred on the canvas origin. [radius] is the body radius
/// in pixels. All art is vector-drawn, so no image assets are needed.
void paintCharacter(
  Canvas c,
  CharacterDef d,
  double radius, {
  double time = 0,
  bool moving = false,
  bool flipX = false,
  double attack = 0,
}) {
  c.drawOval(
    Rect.fromCenter(
        center: Offset(0, radius * 0.98),
        width: radius * 1.7,
        height: radius * 0.42),
    Paint()..color = const Color(0x44000000),
  );
  c.save();
  final bob = moving ? -sin(time * 16).abs() * 0.08 : sin(time * 3) * 0.025;
  c.scale(flipX ? -radius : radius, radius);
  c.translate(0, bob);
  if (moving) c.rotate(sin(time * 16) * 0.07);
  final sq = 1 + attack * 0.14;
  c.scale(sq, 1 / sq);
  switch (d.id) {
    case 'chad':
      _chad(c);
      break;
    case 'clown':
      _clown(c);
      break;
    case 'frog':
      _frog(c);
      break;
    case 'skull':
      _skull(c);
      break;
    case 'cat':
      _cat(c);
      break;
    default:
      _chad(c);
  }
  c.restore();
}

void drawHpBar(Canvas c, Offset center, double width, double frac) {
  final f = frac.clamp(0.0, 1.0).toDouble();
  final back = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: width + 4, height: 9),
      const Radius.circular(5));
  c.drawRRect(back, Paint()..color = const Color(0xCC000000));
  final color = f > 0.5
      ? const Color(0xFF4CD964)
      : (f > 0.25 ? const Color(0xFFFFCC00) : const Color(0xFFFF3B30));
  final bar = RRect.fromRectAndRadius(
      Rect.fromLTWH(center.dx - width / 2, center.dy - 3, width * f, 6),
      const Radius.circular(3));
  c.drawRRect(bar, Paint()..color = color);
}

void _chad(Canvas c) {
  const skin = 0xFFE8B98A;
  c.drawRRect(_rr(-0.7, 0.0, 1.4, 1.0, 0.3), _fill(0xFF2D6CDF));
  c.drawCircle(const Offset(0, 0.5), 0.13, _fill(0xFFFFD23F));
  c.drawCircle(const Offset(-0.8, 0.38), 0.27, _fill(skin));
  c.drawCircle(const Offset(0.8, 0.38), 0.27, _fill(skin));
  c.drawRRect(_rr(-0.5, -1.0, 1.0, 1.15, 0.3), _fill(skin));
  c.drawRRect(_rr(-0.53, -1.05, 1.06, 0.34, 0.2), _fill(0xFF1B1B1B));
  c.drawRRect(_rr(-0.47, -0.58, 0.94, 0.22, 0.06), _fill(0xFF111111));
  c.drawLine(const Offset(-0.34, -0.5), const Offset(-0.18, -0.5),
      _stroke(0xFFFFFFFF, 0.04));
  c.drawLine(const Offset(0.18, -0.5), const Offset(0.34, -0.5),
      _stroke(0xFFFFFFFF, 0.04));
  final smirk = Path()
    ..moveTo(-0.22, -0.05)
    ..quadraticBezierTo(0, 0.08, 0.3, -0.14);
  c.drawPath(smirk, _stroke(0xFF5A3A22, 0.05));
  c.drawLine(const Offset(0, -0.3), const Offset(0.04, -0.15),
      _stroke(0xFFC99467, 0.04));
}

void _clown(Canvas c) {
  c.drawRRect(_rr(-0.55, 0.1, 1.1, 0.9, 0.4), _fill(0xFFE63946));
  c.drawCircle(const Offset(-0.25, 0.5), 0.1, _fill(0xFFFFD23F));
  c.drawCircle(const Offset(0.2, 0.7), 0.1, _fill(0xFFFFD23F));
  c.drawCircle(const Offset(0.1, 0.35), 0.08, _fill(0xFFFFD23F));
  c.drawOval(_oval(-0.3, 0.98, 0.5, 0.25), _fill(0xFF3A86FF));
  c.drawOval(_oval(0.3, 0.98, 0.5, 0.25), _fill(0xFF3A86FF));
  c.drawCircle(const Offset(-0.62, -0.45), 0.34, _fill(0xFF2EC4B6));
  c.drawCircle(const Offset(0.62, -0.45), 0.34, _fill(0xFF2EC4B6));
  c.drawCircle(const Offset(0, -0.3), 0.66, _fill(0xFFFFF5F0));
  final hat = Path()
    ..moveTo(-0.3, -0.85)
    ..lineTo(0, -1.35)
    ..lineTo(0.3, -0.85)
    ..close();
  c.drawPath(hat, _fill(0xFF7B2CBF));
  c.drawCircle(const Offset(0, -1.37), 0.1, _fill(0xFFFFD23F));
  c.drawCircle(const Offset(-0.25, -0.45), 0.15, _stroke(0xFF3A86FF, 0.05));
  c.drawCircle(const Offset(0.25, -0.45), 0.15, _stroke(0xFF3A86FF, 0.05));
  c.drawCircle(const Offset(-0.25, -0.45), 0.07, _fill(0xFF111111));
  c.drawCircle(const Offset(0.25, -0.45), 0.07, _fill(0xFF111111));
  c.drawCircle(const Offset(0, -0.25), 0.17, _fill(0xFFFF2D2D));
  c.drawCircle(const Offset(-0.05, -0.3), 0.04, _fill(0xFFFFFFFF));
  c.drawArc(_oval(0, -0.12, 0.8, 0.5), 0.15, pi - 0.3, false,
      _stroke(0xFFE63946, 0.09));
}

void _frog(Canvas c) {
  c.drawOval(_oval(0, 0.55, 1.3, 0.95), _fill(0xFF3FA34D));
  c.drawOval(_oval(0, 0.65, 0.8, 0.6), _fill(0xFFB7E4A0));
  c.drawOval(_oval(-0.5, 0.98, 0.5, 0.22), _fill(0xFF2E7D32));
  c.drawOval(_oval(0.5, 0.98, 0.5, 0.22), _fill(0xFF2E7D32));
  c.drawOval(_oval(0, -0.2, 1.7, 1.1), _fill(0xFF4CAF50));
  c.drawCircle(const Offset(-0.5, -0.75), 0.34, _fill(0xFF4CAF50));
  c.drawCircle(const Offset(0.5, -0.75), 0.34, _fill(0xFF4CAF50));
  c.drawCircle(const Offset(-0.5, -0.75), 0.26, _fill(0xFFFFFFFF));
  c.drawCircle(const Offset(0.5, -0.75), 0.26, _fill(0xFFFFFFFF));
  c.drawCircle(const Offset(-0.45, -0.72), 0.12, _fill(0xFF111111));
  c.drawCircle(const Offset(0.55, -0.72), 0.12, _fill(0xFF111111));
  c.drawCircle(const Offset(-0.49, -0.77), 0.04, _fill(0xFFFFFFFF));
  c.drawCircle(const Offset(0.51, -0.77), 0.04, _fill(0xFFFFFFFF));
  c.drawArc(_oval(0, -0.05, 1.1, 0.55), 0.2, pi - 0.4, false,
      _stroke(0xFF1B5E20, 0.06));
  c.drawCircle(const Offset(-0.1, -0.35), 0.04, _fill(0xFF1B5E20));
  c.drawCircle(const Offset(0.1, -0.35), 0.04, _fill(0xFF1B5E20));
  c.drawCircle(const Offset(-0.68, -0.1), 0.12, _fill(0x55FF6B9D));
  c.drawCircle(const Offset(0.68, -0.1), 0.12, _fill(0x55FF6B9D));
}

void _skull(Canvas c) {
  c.drawRRect(_rr(-0.6, 0.1, 1.2, 0.9, 0.35), _fill(0xFF2B2D42));
  c.drawLine(const Offset(-0.15, 0.2), const Offset(-0.15, 0.55),
      _stroke(0xFFFFFFFF, 0.04));
  c.drawLine(const Offset(0.15, 0.2), const Offset(0.15, 0.5),
      _stroke(0xFFFFFFFF, 0.04));
  c.drawCircle(const Offset(0, -0.3), 0.8, _fill(0xFF2B2D42));
  c.drawCircle(const Offset(0, -0.32), 0.62, _fill(0xFFF2F2E9));
  c.drawRRect(_rr(-0.34, 0.0, 0.68, 0.34, 0.12), _fill(0xFFF2F2E9));
  c.drawOval(_oval(-0.25, -0.35, 0.3, 0.38), _fill(0xFF0D0D12));
  c.drawOval(_oval(0.25, -0.35, 0.3, 0.38), _fill(0xFF0D0D12));
  c.drawCircle(const Offset(-0.25, -0.33), 0.05, _fill(0xFFFF4D4D));
  c.drawCircle(const Offset(0.25, -0.33), 0.05, _fill(0xFFFF4D4D));
  final nose = Path()
    ..moveTo(0, -0.14)
    ..lineTo(-0.07, 0.0)
    ..lineTo(0.07, 0.0)
    ..close();
  c.drawPath(nose, _fill(0xFF0D0D12));
  for (final x in [-0.2, -0.07, 0.07, 0.2]) {
    c.drawLine(Offset(x, 0.12), Offset(x, 0.3), _stroke(0xFF7A7A80, 0.03));
  }
  final crack = Path()
    ..moveTo(0.2, -0.9)
    ..lineTo(0.1, -0.72)
    ..lineTo(0.22, -0.62);
  c.drawPath(crack, _stroke(0xFF9A9A90, 0.03));
}

void _cat(Canvas c) {
  final tail = Path()
    ..moveTo(0.5, 0.85)
    ..quadraticBezierTo(1.15, 0.95, 1.0, 0.2);
  c.drawPath(tail, _stroke(0xFFFF9F1C, 0.22));
  c.drawCircle(const Offset(0, 0.55), 0.5, _fill(0xFFFF9F1C));
  c.drawCircle(const Offset(0, 0.62), 0.28, _fill(0xFFFFE8C2));
  c.drawOval(_oval(-0.28, 0.98, 0.34, 0.2), _fill(0xFFFFE8C2));
  c.drawOval(_oval(0.28, 0.98, 0.34, 0.2), _fill(0xFFFFE8C2));
  final earL = Path()
    ..moveTo(-0.66, -0.4)
    ..lineTo(-0.55, -1.12)
    ..lineTo(-0.1, -0.78)
    ..close();
  final earR = Path()
    ..moveTo(0.66, -0.4)
    ..lineTo(0.55, -1.12)
    ..lineTo(0.1, -0.78)
    ..close();
  c.drawPath(earL, _fill(0xFFFF9F1C));
  c.drawPath(earR, _fill(0xFFFF9F1C));
  final inL = Path()
    ..moveTo(-0.55, -0.6)
    ..lineTo(-0.5, -0.95)
    ..lineTo(-0.28, -0.76)
    ..close();
  final inR = Path()
    ..moveTo(0.55, -0.6)
    ..lineTo(0.5, -0.95)
    ..lineTo(0.28, -0.76)
    ..close();
  c.drawPath(inL, _fill(0xFFFF8FA3));
  c.drawPath(inR, _fill(0xFFFF8FA3));
  c.drawCircle(const Offset(0, -0.25), 0.68, _fill(0xFFFF9F1C));
  for (final x in [-0.12, 0.0, 0.12]) {
    c.drawLine(Offset(x, -0.92), Offset(x, -0.72), _stroke(0xFFD97B00, 0.04));
  }
  c.drawOval(_oval(0, -0.05, 0.5, 0.32), _fill(0xFFFFE8C2));
  c.drawOval(_oval(-0.27, -0.35, 0.26, 0.3), _fill(0xFFCDFF4F));
  c.drawOval(_oval(0.27, -0.35, 0.26, 0.3), _fill(0xFFCDFF4F));
  c.drawOval(_oval(-0.27, -0.35, 0.06, 0.24), _fill(0xFF111111));
  c.drawOval(_oval(0.27, -0.35, 0.06, 0.24), _fill(0xFF111111));
  final nose = Path()
    ..moveTo(-0.06, -0.14)
    ..lineTo(0.06, -0.14)
    ..lineTo(0, -0.07)
    ..close();
  c.drawPath(nose, _fill(0xFFFF6B8B));
  c.drawArc(_oval(-0.08, -0.03, 0.16, 0.12), 0, pi, false,
      _stroke(0xFF5A3A22, 0.03));
  c.drawArc(_oval(0.08, -0.03, 0.16, 0.12), 0, pi, false,
      _stroke(0xFF5A3A22, 0.03));
  for (final s in [-1.0, 1.0]) {
    c.drawLine(Offset(0.35 * s, -0.08), Offset(0.95 * s, -0.16),
        _stroke(0xFFFFFFFF, 0.025));
    c.drawLine(Offset(0.35 * s, -0.01), Offset(0.95 * s, 0.05),
        _stroke(0xFFFFFFFF, 0.025));
  }
}

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

/// Animated (idle bobbing) character preview.
class AnimatedCharacter extends StatefulWidget {
  const AnimatedCharacter({
    super.key,
    required this.def,
    this.size = 160,
    this.locked = false,
  });

  final CharacterDef def;
  final double size;
  final bool locked;

  @override
  State<AnimatedCharacter> createState() => _AnimatedCharacterState();
}

class _AnimatedCharacterState extends State<AnimatedCharacter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget w = CustomPaint(
      size: Size(widget.size, widget.size),
      painter: _CharPainter(widget.def, _c),
    );
    if (widget.locked) {
      w = ColorFiltered(
        colorFilter:
            ColorFilter.mode(Colors.black.withAlpha(160), BlendMode.srcATop),
        child: w,
      );
    }
    return w;
  }
}

class _CharPainter extends CustomPainter {
  _CharPainter(this.def, this.anim) : super(repaint: anim);
  final CharacterDef def;
  final Animation<double> anim;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    paintCharacter(canvas, def, size.width * 0.36, time: anim.value * 60);
  }

  @override
  bool shouldRepaint(covariant _CharPainter old) => old.def != def;
}

/// Static (non-animated) small icon of a character.
class CharacterIcon extends StatelessWidget {
  const CharacterIcon({
    super.key,
    required this.def,
    this.size = 56,
    this.locked = false,
  });

  final CharacterDef def;
  final double size;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    Widget w = CustomPaint(
      size: Size(size, size),
      painter: _StaticPainter(def),
    );
    if (locked) {
      w = ColorFiltered(
        colorFilter:
            ColorFilter.mode(Colors.black.withAlpha(170), BlendMode.srcATop),
        child: w,
      );
    }
    return w;
  }
}

class _StaticPainter extends CustomPainter {
  _StaticPainter(this.def);
  final CharacterDef def;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    paintCharacter(canvas, def, size.width * 0.36);
  }

  @override
  bool shouldRepaint(covariant _StaticPainter old) => old.def != def;
}