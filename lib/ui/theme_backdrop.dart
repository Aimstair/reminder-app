/// Behind a themed view (THM-3, designs T01–T07, T19–T35): the header scene with
/// its themed edge, which scrolls away with the list, and the falling particles (THM-4, PRF-15).
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'motion.dart';
import 'themes.dart';

class ThemeBackdrop extends StatelessWidget {
  const ThemeBackdrop({super.key, required this.scroll, required this.particles});

  /// The list's scroll offset; the scene moves up with it.
  final ValueListenable<double> scroll;

  /// PRF-15 (falling effects) — Reduce Motion turns them off as well (THM-4).
  final bool particles;

  @override
  Widget build(BuildContext context) {
    final art = ThemeArt.of(context);
    final scene = art.sceneAsset;
    final moving = particles && art.particle != Particle.none && !reduceMotion(context);
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (scene != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ValueListenableBuilder<double>(
                valueListenable: scroll,
                builder: (_, y, child) => Transform.translate(offset: Offset(0, -math.max(0.0, y)), child: child),
                child: Image.asset(
                  scene,
                  fit: BoxFit.fitWidth,
                  alignment: Alignment.topCenter,
                  gaplessPlayback: true,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          if (moving) ParticleField(kind: art.particle, dark: art.dark),
        ],
      ),
    );
  }
}

/// Snow falls, petals drift and spin, stars twinkle in place, bubbles rise, leaves drift down and
/// turn (THM-4, designs T01–T07, T19–T22). Positions are a pure
/// function of time, so nothing is allocated per frame.
class ParticleField extends StatefulWidget {
  const ParticleField({super.key, required this.kind, required this.dark});
  final Particle kind;
  final bool dark;

  @override
  State<ParticleField> createState() => _ParticleFieldState();
}

class _ParticleFieldState extends State<ParticleField> with SingleTickerProviderStateMixin {
  final _time = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker((d) => _time.value = d.inMicroseconds / 1e6);
  late List<_Flake> _flakes = _make(widget.kind);

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void didUpdateWidget(ParticleField old) {
    super.didUpdateWidget(old);
    if (old.kind != widget.kind) _flakes = _make(widget.kind);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  static List<_Flake> _make(Particle kind) {
    final r = math.Random(7);
    double between(double a, double b) => a + r.nextDouble() * (b - a);
    final n = switch (kind) {
      Particle.snow => 26,
      Particle.petals => 18,
      Particle.stars => 14,
      Particle.bubbles => 16,
      Particle.leaves => 14,
      Particle.none => 0,
    };
    return List.generate(
      n,
      (_) => _Flake(
        x: r.nextDouble(),
        y: kind == Particle.stars ? between(0.28, 0.98) : r.nextDouble(),
        size: switch (kind) {
          Particle.snow => between(1.4, 4.0),
          Particle.stars => between(1.6, 3.4),
          Particle.bubbles => between(2.5, 6.0),
          Particle.leaves => between(1.0, 1.5),
          _ => 1,
        },
        opacity: switch (kind) {
          Particle.snow => between(0.35, 0.8),
          Particle.petals => between(0.45, 0.85),
          Particle.bubbles => between(0.35, 0.65),
          Particle.leaves => between(0.45, 0.8),
          _ => between(0.25, 0.6),
        },
        speed: switch (kind) {
          Particle.snow => between(18, 40),
          Particle.petals => between(14, 28),
          Particle.bubbles => -between(10, 22), // rising slowly
          Particle.leaves => between(16, 30),
          _ => 0,
        },
        sway: switch (kind) {
          Particle.snow => between(6, 14),
          Particle.petals => between(16, 28),
          Particle.bubbles => between(4, 9),
          Particle.leaves => between(18, 32),
          _ => 0,
        },
        freq: between(0.3, 0.8),
        phase: between(0, math.pi * 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(painter: _ParticlePainter(_flakes, widget.kind, widget.dark, _time), size: Size.infinite),
  );
}

@immutable
class _Flake {
  const _Flake({
    required this.x,
    required this.y,
    required this.size,
    required this.opacity,
    required this.speed,
    required this.sway,
    required this.freq,
    required this.phase,
  });

  /// Start position as a fraction of the field; [speed] in pt/s, [sway] in pt.
  final double x, y, size, opacity, speed, sway, freq, phase;
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter(this.flakes, this.kind, this.dark, this.time) : super(repaint: time);
  final List<_Flake> flakes;
  final Particle kind;
  final bool dark;
  final ValueListenable<double> time;

  // Colors from the designs (themes.html, particles()).
  Color get _color => switch (kind) {
    Particle.snow => dark ? const Color(0xFFFFFFFF) : const Color(0xFFB8CCDD),
    Particle.petals => dark ? const Color(0xFFFF9BBE) : const Color(0xFFFFA6C1),
    Particle.bubbles => dark ? const Color(0xFF9ED8F0) : const Color(0xFF5FB4DC),
    _ => const Color(0xFFC9D1FF),
  };

  static const _leafLight = [Color(0xFFD2601A), Color(0xFFE8A33A), Color(0xFFB2361A), Color(0xFFE07A2B)];
  static const _leafDark = [Color(0xFFC8551A), Color(0xFFD9902E), Color(0xFFA8341A)];
  static final _leaf = Path()
    ..moveTo(0, -7)
    ..quadraticBezierTo(6, -3, 0, 7)
    ..quadraticBezierTo(-6, -3, 0, -7)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final paint = Paint()..isAntiAlias = true;
    final base = _color;
    final h = size.height + 20; // fall from just above the top to just below the bottom
    for (final (i, f) in flakes.indexed) {
      final sway = math.sin(t * f.freq + f.phase) * f.sway;
      final x = f.x * size.width + sway;
      final y = (f.y * h + t * f.speed) % h - 10; // % keeps rising bubbles in range too
      switch (kind) {
        case Particle.snow:
          paint.color = base.withValues(alpha: f.opacity);
          canvas.drawCircle(Offset(x, y), f.size, paint);
        case Particle.petals:
          paint.color = base.withValues(alpha: f.opacity);
          canvas
            ..save()
            ..translate(x, y)
            ..rotate(f.phase + t * f.freq * 1.6)
            ..drawOval(const Rect.fromLTWH(-3.2, -5.2, 6.4, 10.4), paint)
            ..restore();
        case Particle.stars:
          // Four-point twinkle at a fixed spot, fading in and out.
          final a = f.opacity * (0.55 + 0.45 * math.sin(t * f.freq * 2 + f.phase));
          paint.color = base.withValues(alpha: a.clamp(0, 1));
          final cx = f.x * size.width, cy = f.y * size.height, r = f.size * 2.4;
          final p = Path()
            ..moveTo(cx, cy - r)
            ..quadraticBezierTo(cx, cy, cx + r, cy)
            ..quadraticBezierTo(cx, cy, cx, cy + r)
            ..quadraticBezierTo(cx, cy, cx - r, cy)
            ..quadraticBezierTo(cx, cy, cx, cy - r)
            ..close();
          canvas.drawPath(p, paint);
        case Particle.bubbles:
          // Outlined bubble with a small highlight (T19).
          final o = Offset(x, y);
          canvas
            ..drawCircle(o, f.size, Paint()..color = base.withValues(alpha: 0.08))
            ..drawCircle(
              o,
              f.size,
              Paint()
                ..color = base.withValues(alpha: f.opacity)
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.2,
            )
            ..drawCircle(
              o.translate(-f.size * 0.35, -f.size * 0.35),
              f.size * 0.22,
              Paint()..color = const Color(0x99FFFFFF),
            );
        case Particle.leaves:
          final cols = dark ? _leafDark : _leafLight;
          paint.color = cols[i % cols.length].withValues(alpha: f.opacity);
          canvas
            ..save()
            ..translate(x, y)
            ..rotate(f.phase + t * f.freq * 1.2)
            ..scale(f.size)
            ..drawPath(_leaf, paint)
            ..restore();
        case Particle.none:
      }
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter old) => old.kind != kind || old.dark != dark || old.flakes != flakes;
}
