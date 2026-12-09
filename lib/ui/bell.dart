/// The bell mascot (DS8). Vector stand-in drawn in code until the AI → Rive asset (DS9) exists;
/// same moods as the planned state machine. Appears only in onboarding, empty states and celebrations.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'themes.dart';

enum BellMood { calm, happy, ringing, thinking, party }

class Bell extends StatefulWidget {
  const Bell({super.key, this.size = 96, this.mood = BellMood.calm, this.costume});
  final double size;
  final BellMood mood;

  /// THM-3: the active theme's costume unless given (the theme picker shows each one).
  final Costume? costume;

  @override
  State<Bell> createState() => _BellState();
}

class _BellState extends State<Bell> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: _period(widget.mood))..repeat();
  }

  @override
  void didUpdateWidget(Bell old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood) _c.duration = _period(widget.mood);
    if (!_c.isAnimating) _c.repeat();
  }

  static Duration _period(BellMood m) => switch (m) {
    BellMood.ringing => const Duration(milliseconds: 700),
    BellMood.happy || BellMood.party => const Duration(milliseconds: 1200),
    _ => const Duration(milliseconds: 3200),
  };

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            painter: _BellPainter(
              t: reduceMotion ? 0 : _c.value,
              mood: widget.mood,
              dark: Theme.of(context).brightness == Brightness.dark,
              costume: widget.costume ?? ThemeArt.of(context).costume,
            ),
          ),
        ),
      ),
    );
  }
}

class _BellPainter extends CustomPainter {
  _BellPainter({required this.t, required this.mood, required this.dark, this.costume = Costume.none});
  final double t;
  final BellMood mood;
  final bool dark;
  final Costume costume;

  /// Night Sky's bell sleeps unless something is happening (design T09).
  bool get _sleepy => costume == Costume.nightcap && (mood == BellMood.calm || mood == BellMood.thinking);

  static const _gold = Color(0xFFFFC53D);
  static const _goldDark = Color(0xFFF2A007);
  static const _ink = Color(0xFF3A2A12);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final wave = math.sin(t * 2 * math.pi);
    final swing = switch (mood) {
      BellMood.ringing => wave * 0.26,
      BellMood.happy || BellMood.party => wave * 0.08,
      BellMood.thinking => wave * 0.04 - 0.08,
      BellMood.calm => wave * 0.05,
    };
    final bounce = (mood == BellMood.happy || mood == BellMood.party) ? -wave.abs() * s * 0.04 : 0.0;

    // Soft shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 0.5, s * 0.93), width: s * 0.5, height: s * 0.07),
      Paint()..color = Colors.black.withValues(alpha: dark ? 0.35 : 0.08),
    );

    if (mood == BellMood.party) _confetti(canvas, s);
    if (mood == BellMood.ringing) _soundWaves(canvas, s, wave);

    canvas.save();
    canvas.translate(s * 0.5, s * 0.12 + bounce);
    canvas.rotate(swing);
    canvas.translate(-s * 0.5, -s * 0.12);

    // Hanger loop (hats cover it; the sakura flower sits beside it)
    if (costume == Costume.none || costume == Costume.sakura) {
      canvas.drawCircle(
        Offset(s * 0.5, s * 0.12),
        s * 0.055,
        Paint()
          ..color = _goldDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.03,
      );
    }

    // Clapper (swings opposite)
    final clapX = s * 0.5 - swing * s * 0.25;
    canvas.drawCircle(Offset(clapX, s * 0.8), s * 0.07, Paint()..color = _goldDark);

    // Body
    final body = Path()
      ..moveTo(s * 0.5, s * 0.16)
      ..cubicTo(s * 0.27, s * 0.16, s * 0.24, s * 0.36, s * 0.24, s * 0.5)
      ..cubicTo(s * 0.24, s * 0.62, s * 0.2, s * 0.68, s * 0.13, s * 0.74)
      ..quadraticBezierTo(s * 0.11, s * 0.78, s * 0.16, s * 0.78)
      ..lineTo(s * 0.84, s * 0.78)
      ..quadraticBezierTo(s * 0.89, s * 0.78, s * 0.87, s * 0.74)
      ..cubicTo(s * 0.8, s * 0.68, s * 0.76, s * 0.62, s * 0.76, s * 0.5)
      ..cubicTo(s * 0.76, s * 0.36, s * 0.73, s * 0.16, s * 0.5, s * 0.16)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_gold, _goldDark],
        ).createShader(Rect.fromLTWH(0, 0, s, s)),
    );
    // Rim
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(s * 0.12, s * 0.74, s * 0.76, s * 0.06), Radius.circular(s * 0.03)),
      Paint()..color = _goldDark,
    );
    // Highlight
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.36, s * 0.3)
        ..quadraticBezierTo(s * 0.31, s * 0.42, s * 0.32, s * 0.55),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s * 0.035,
    );

    _face(canvas, s);
    if (costume != Costume.none) _costume(canvas, s);
    canvas.restore();
  }

  /// Costumes from the approved designs (T09, themes.html bell()), drawn in the design's 100-unit
  /// bell space mapped onto this bell.
  void _costume(Canvas canvas, double s) {
    const k = 0.0115;
    canvas
      ..save()
      ..translate(s * (0.5 - 50 * k), s * (0.16 - 21 * k))
      ..scale(s * k);
    Paint fill(int c) => Paint()..color = Color(c);
    switch (costume) {
      case Costume.santa:
        canvas
          ..drawPath(
            Path()
              ..moveTo(29, 27)
              ..quadraticBezierTo(36, 6, 62, 6)
              ..quadraticBezierTo(80, 6, 86, 18)
              ..lineTo(80, 22)
              ..quadraticBezierTo(74, 14, 66, 16)
              ..quadraticBezierTo(70, 22, 71, 27)
              ..close(),
            fill(0xFFD7263D),
          )
          ..drawPath(
            Path()
              ..moveTo(66, 16)
              ..quadraticBezierTo(74, 14, 80, 22),
            Paint()
              ..color = const Color(0xFFA8172B)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          )
          ..drawRRect(RRect.fromLTRBR(25, 23, 75, 33, const Radius.circular(5)), fill(0xFFFFFFFF))
          ..drawCircle(const Offset(84, 21), 5.5, fill(0xFFFFFFFF));
      case Costume.sakura:
        canvas
          ..save()
          ..translate(70, 31);
        for (var a = 0; a < 5; a++) {
          canvas
            ..save()
            ..rotate(a * 2 * math.pi / 5)
            ..drawOval(Rect.fromCenter(center: const Offset(0, -6.5), width: 9.2, height: 13.6), fill(0xFFFFB7CC))
            ..restore();
        }
        canvas
          ..drawCircle(Offset.zero, 3, fill(0xFFE0457B))
          ..restore()
          ..drawPath(
            Path()
              ..moveTo(58, 26)
              ..quadraticBezierTo(63, 22, 66, 26)
              ..quadraticBezierTo(62, 30, 58, 26)
              ..close(),
            fill(0xFF7FB069),
          );
      case Costume.knight:
        canvas
          ..drawPath(
            Path()
              ..moveTo(27, 46)
              ..lineTo(27, 34)
              ..quadraticBezierTo(27, 15, 50, 14)
              ..quadraticBezierTo(73, 15, 73, 34)
              ..lineTo(73, 46)
              ..lineTo(66, 46)
              ..lineTo(66, 40)
              ..lineTo(34, 40)
              ..lineTo(34, 46)
              ..close(),
            fill(0xFF9AA3AF),
          )
          ..drawPath(
            Path()
              ..moveTo(27, 34)
              ..quadraticBezierTo(27, 15, 50, 14)
              ..quadraticBezierTo(60, 14, 66, 19)
              ..quadraticBezierTo(50, 18, 40, 26)
              ..quadraticBezierTo(33, 32, 32, 40)
              ..lineTo(27, 40)
              ..close(),
            fill(0xFFC3CAD3),
          )
          ..drawRRect(RRect.fromLTRBR(47.5, 38, 52.5, 49, const Radius.circular(2)), fill(0xFF7D8693))
          ..drawCircle(const Offset(31, 38), 1.6, fill(0xFF6B7380))
          ..drawCircle(const Offset(69, 38), 1.6, fill(0xFF6B7380))
          ..drawPath(
            Path()
              ..moveTo(50, 14)
              ..quadraticBezierTo(60, 0, 78, 4)
              ..quadraticBezierTo(66, 8, 62, 16)
              ..close(),
            fill(0xFFB3122B),
          )
          ..drawPath(
            Path()
              ..moveTo(52, 13)
              ..quadraticBezierTo(58, 4, 70, 5),
            Paint()
              ..color = const Color(0xFFE04A5E)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
      case Costume.nightcap:
        canvas
          ..drawPath(
            Path()
              ..moveTo(27, 32)
              ..quadraticBezierTo(30, 10, 52, 10)
              ..quadraticBezierTo(72, 10, 80, 28)
              ..quadraticBezierTo(84, 40, 90, 44)
              ..lineTo(84, 48)
              ..quadraticBezierTo(78, 38, 72, 34)
              ..lineTo(73, 34)
              ..quadraticBezierTo(50, 26, 27, 32)
              ..close(),
            fill(0xFF3B4A9C),
          )
          ..drawRRect(RRect.fromLTRBR(25, 27, 75, 36, const Radius.circular(4.5)), fill(0xFFE6E9FF))
          ..drawPath(_star(87, 47.5, 5.2, 2.4), fill(0xFFFFD24A));
        if (_sleepy) {
          // Floating "z z", drifting up with the breathing cycle.
          final drift = math.sin(t * 2 * math.pi) * 1.5;
          for (final (x, y, size) in [(78.0, 4.0 + drift, 11.0), (86.0, -2.0 + drift, 8.0)]) {
            (TextPainter(
              text: TextSpan(
                text: 'z',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: size,
                  color: const Color(0xFF9DB2FF),
                ),
              ),
              textDirection: TextDirection.ltr,
            )..layout()).paint(canvas, Offset(x, y));
          }
        }
      case Costume.sailor: // Ocean (T19, T09)
        canvas
          ..drawPath(
            Path()
              ..moveTo(24, 31)
              ..quadraticBezierTo(26, 15, 50, 14)
              ..quadraticBezierTo(74, 15, 76, 31)
              ..close(),
            fill(0xFFFFFFFF),
          )
          ..drawPath(
            Path()
              ..moveTo(30, 21)
              ..quadraticBezierTo(50, 12, 70, 21),
            Paint()
              ..color = const Color(0xFFDCE8F0)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          )
          ..drawRRect(RRect.fromLTRBR(22, 26, 78, 35, const Radius.circular(4.5)), fill(0xFF0B4F6C))
          ..drawRect(const Rect.fromLTRB(22, 30, 78, 32), fill(0xFF0E6A8F))
          ..drawPath(
            Path()
              ..moveTo(50, 27.5)
              ..lineTo(50, 32.5)
              ..moveTo(47.5, 30)
              ..lineTo(52.5, 30),
            Paint()
              ..color = const Color(0xFFFFD25A)
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..strokeWidth = 1.6,
          );
      case Costume.beanie: // Autumn (T21, T09)
        final rib = Paint()
          ..color = const Color(0xFFB24E12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6;
        canvas.drawPath(
          Path()
            ..moveTo(27, 34)
            ..quadraticBezierTo(27, 12, 50, 12)
            ..quadraticBezierTo(73, 12, 73, 34)
            ..close(),
          fill(0xFFD2601A),
        );
        for (final x in [36.0, 43.0, 50.0, 57.0, 64.0]) {
          canvas.drawPath(
            Path()
              ..moveTo(x, 15)
              ..quadraticBezierTo(x - 1, 24, x, 32),
            rib,
          );
        }
        canvas
          ..drawRRect(RRect.fromLTRBR(24, 27, 76, 37, const Radius.circular(5)), fill(0xFFA8461A))
          ..drawCircle(const Offset(50, 9), 6.5, fill(0xFFF7D9B5))
          ..drawPath(
            Path()
              ..moveTo(74, 30)
              ..quadraticBezierTo(84, 24, 88, 32)
              ..quadraticBezierTo(82, 38, 74, 30)
              ..close(),
            fill(0xFFE8A33A),
          );
      case Costume.none:
    }
    canvas.restore();
  }

  static Path _star(double cx, double cy, double outer, double inner) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outer : inner;
      final a = -math.pi / 2 + i * math.pi / 5;
      final o = Offset(cx + r * math.cos(a), cy + r * math.sin(a));
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    return p..close();
  }

  void _face(Canvas canvas, double s) {
    final ink = Paint()..color = _ink;
    final stroke = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * 0.028;
    final eyeY = s * 0.5;
    // Blink every few seconds when calm.
    final blink = mood == BellMood.calm && t > 0.92;
    for (final x in [s * 0.42, s * 0.58]) {
      if (mood == BellMood.happy || mood == BellMood.party) {
        canvas.drawArc(
          Rect.fromCenter(center: Offset(x, eyeY + s * 0.01), width: s * 0.07, height: s * 0.06),
          math.pi,
          math.pi,
          false,
          stroke,
        );
      } else if (_sleepy) {
        // Closed, sleeping eyes (design T09).
        canvas.drawArc(
          Rect.fromCenter(center: Offset(x, eyeY - s * 0.005), width: s * 0.07, height: s * 0.05),
          0.1,
          math.pi - 0.2,
          false,
          stroke,
        );
      } else if (blink) {
        canvas.drawLine(Offset(x - s * 0.025, eyeY), Offset(x + s * 0.025, eyeY), stroke);
      } else {
        canvas.drawOval(Rect.fromCenter(center: Offset(x, eyeY), width: s * 0.05, height: s * 0.065), ink);
      }
    }
    // Cheeks
    final cheek = Paint()..color = const Color(0xFFFF8A65).withValues(alpha: 0.45);
    canvas.drawCircle(Offset(s * 0.35, s * 0.57), s * 0.03, cheek);
    canvas.drawCircle(Offset(s * 0.65, s * 0.57), s * 0.03, cheek);
    // Mouth
    switch (mood) {
      case BellMood.thinking:
        canvas.drawLine(Offset(s * 0.47, s * 0.6), Offset(s * 0.54, s * 0.59), stroke);
      case BellMood.ringing:
        canvas.drawOval(Rect.fromCenter(center: Offset(s * 0.5, s * 0.6), width: s * 0.06, height: s * 0.07), ink);
      default:
        canvas.drawArc(
          Rect.fromCenter(center: Offset(s * 0.5, s * 0.575), width: s * 0.1, height: s * 0.07),
          0.15,
          math.pi - 0.3,
          false,
          stroke,
        );
    }
  }

  void _soundWaves(Canvas canvas, double s, double wave) {
    final p = Paint()
      ..color = _goldDark.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * 0.025;
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 2; i++) {
        final r = s * (0.12 + i * 0.08) * (1 + wave.abs() * 0.1);
        final c = Offset(s * 0.5 + side * s * 0.36, s * 0.42);
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: r),
          side < 0 ? math.pi * 0.75 : -math.pi * 0.25,
          math.pi * 0.5,
          false,
          p,
        );
      }
    }
  }

  void _confetti(Canvas canvas, double s) {
    const colors = [Color(0xFFFF2D55), Color(0xFF34C759), Color(0xFF007AFF), Color(0xFF5856D6), Color(0xFFFF9500)];
    final rnd = math.Random(7);
    for (var i = 0; i < 14; i++) {
      final x = rnd.nextDouble() * s;
      final y = ((rnd.nextDouble() + t) % 1.0) * s * 0.9;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * 6 + i);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: s * 0.04, height: s * 0.018),
        Paint()..color = colors[i % colors.length],
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BellPainter old) => old.t != t || old.mood != mood || old.dark != dark || old.costume != costume;
}

/// THM-9: the small bell in a view header. A tap rings it briefly, then [onTap] opens Themes.
class HeaderBell extends StatefulWidget {
  const HeaderBell({super.key, required this.onTap, required this.label, this.size = 44});
  final VoidCallback onTap;

  /// Screen-reader label ("Themes").
  final String label;
  final double size;

  @override
  State<HeaderBell> createState() => _HeaderBellState();
}

class _HeaderBellState extends State<HeaderBell> {
  bool _ringing = false;

  Future<void> _tap() async {
    if (_ringing) return;
    setState(() => _ringing = true);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    setState(() => _ringing = false);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      child: Bell(size: widget.size, mood: _ringing ? BellMood.ringing : BellMood.calm),
    ),
  );
}
