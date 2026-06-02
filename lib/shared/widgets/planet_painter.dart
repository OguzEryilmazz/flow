
import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/planet_theme.dart';

class PlanetPainter extends CustomPainter {
  final double progress;     // 0.0 – 1.0
  final double wavePhase;    // 0 – 2π
  final double crackOpacity; // 0 – 1
  final double cloudOpacity; // 0 – 1
  final double glowOpacity;  // 0 – 1
  final PlanetType planetType;

  const PlanetPainter({
    required this.progress,
    required this.wavePhase,
    this.crackOpacity = 0.0,
    this.cloudOpacity = 0.0,
    this.glowOpacity  = 0.0,
    this.planetType   = PlanetType.earth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p      = PlanetPalette.of(planetType);
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
    );

    _drawBase(canvas, size, center, radius, p);
    if (progress > 0.04) _drawWater(canvas, size, center, radius, p);
    if (progress > 0.25) _drawVegetation(canvas, size, center, radius, p);
    if (progress > 0.50) _drawRivers(canvas, size, center, radius, p);
    if (glowOpacity  > 0) _drawGlow(canvas, center, radius, p);
    if (crackOpacity > 0) _drawCracks(canvas, size, p);
    if (cloudOpacity > 0) _drawClouds(canvas, size, center, radius, p);
    _drawAtmosphere(canvas, center, radius, p);
    _drawEdgeShine(canvas, center, radius);
  }

  // ── Base ──────────────────────────────────────────────────────────────────
  void _drawBase(Canvas canvas, Size size, Offset center, double radius, PlanetPalette p) {
    final t    = ((progress - 0.04) / 0.96).clamp(0.0, 1.0);
    final base = Color.lerp(p.dryBase, p.wetBase, t)!;
    final dark = Color.lerp(p.dryDark, p.wetDark, t)!;
    final hi   = Color.lerp(base, Colors.white, 0.20)!;

    canvas.drawCircle(
      center, radius,
      Paint()..shader = RadialGradient(
        center: const Alignment(-0.30, -0.35),
        radius: 1.1,
        colors: [hi, base, dark],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  // ── Water ─────────────────────────────────────────────────────────────────
  void _drawWater(Canvas canvas, Size size, Offset center, double radius, PlanetPalette p) {
    final waterY    = size.height * (1.0 - progress.clamp(0.0, 1.0) * 0.72);
    final amplitude = 5.0 + progress * 10.0;

    final path = Path()..moveTo(0, waterY);
    for (double x = 0; x <= size.width; x += 1.5) {
      path.lineTo(
        x,
        waterY
            + sin((x / size.width * 2 * pi) + wavePhase) * amplitude
            + cos((x / size.width * pi * 1.3) + wavePhase * 0.7) * amplitude * 0.4,
      );
    }
    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      path,
      Paint()..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [p.waterSurface, p.waterDeep],
      ).createShader(Rect.fromLTWH(0, waterY, size.width, size.height - waterY)),
    );

    // İkinci dalga — hafif parlak şerit
    final path2 = Path()..moveTo(0, waterY + 2);
    for (double x = 0; x <= size.width; x += 1.5) {
      path2.lineTo(
        x,
        waterY + 2
            + sin((x / size.width * 2 * pi) + wavePhase + 1.0) * amplitude * 0.5,
      );
    }
    path2
      ..lineTo(size.width, waterY + 18)
      ..lineTo(0, waterY + 18)
      ..close();

    canvas.drawPath(
      path2,
      Paint()..color = Colors.white.withOpacity(0.08),
    );
  }

  // ── Vegetation ────────────────────────────────────────────────────────────
  void _drawVegetation(Canvas canvas, Size size, Offset center, double radius, PlanetPalette p) {
    final t   = ((progress - 0.25) / 0.50).clamp(0.0, 1.0);
    final rng = Random(42);
    final cnt = (t * 22).toInt();

    for (int i = 0; i < cnt; i++) {
      final x  = rng.nextDouble() * size.width;
      final y  = rng.nextDouble() * size.height * 0.70 + size.height * 0.08;
      final br = rng.nextDouble() * 13 + 5;
      if ((Offset(x, y) - center).distance > radius * 0.86) continue;

      final veg = Color.lerp(p.vegetation.withOpacity(0.40), p.vegetation, t)!;
      canvas.drawCircle(Offset(x, y), br,      Paint()..color = veg);
      canvas.drawCircle(Offset(x, y), br * 0.5, Paint()..color = Color.lerp(veg, Colors.white, 0.25)!);
    }
  }

  // ── Rivers ────────────────────────────────────────────────────────────────
  void _drawRivers(Canvas canvas, Size size, Offset center, double radius, PlanetPalette p) {
    final t = ((progress - 0.50) / 0.30).clamp(0.0, 1.0);
    final paint = Paint()
      ..color       = p.river.withOpacity(0.55 * t)
      ..strokeWidth = 2.0 + t * 1.5
      ..style       = PaintingStyle.stroke
      ..strokeCap   = StrokeCap.round;

    void drawRiver(List<List<double>> pts) {
      final path = Path()..moveTo(size.width * pts[0][0], size.height * pts[0][1]);
      for (int i = 1; i < pts.length - 1; i++) {
        final mx = size.width  * (pts[i][0] + pts[i+1][0]) / 2;
        final my = size.height * (pts[i][1] + pts[i+1][1]) / 2;
        path.quadraticBezierTo(size.width * pts[i][0], size.height * pts[i][1], mx, my);
      }
      canvas.drawPath(path, paint);
    }

    drawRiver([[0.22, 0.28], [0.32, 0.42], [0.28, 0.58], [0.42, 0.74]]);
    drawRiver([[0.68, 0.22], [0.58, 0.38], [0.62, 0.54], [0.50, 0.70]]);
    if (t > 0.5) {
      drawRiver([[0.15, 0.50], [0.28, 0.62], [0.38, 0.72]]);
    }
  }

  // ── Glow ──────────────────────────────────────────────────────────────────
  void _drawGlow(Canvas canvas, Offset center, double radius, PlanetPalette p) {
    // Dış halo
    canvas.drawCircle(
      center, radius * 1.12,
      Paint()..shader = RadialGradient(
        colors: [Colors.transparent, p.glowColor.withOpacity(glowOpacity * 0.6)],
        stops: const [0.75, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 1.12))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // İç parıltı
    canvas.drawCircle(
      center, radius,
      Paint()..shader = RadialGradient(
        colors: [p.glowColor.withOpacity(glowOpacity * 0.25), Colors.transparent],
        stops: const [0.0, 0.70],
      ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    // Parlayan noktalar
    final rng = Random(99);
    for (int i = 0; i < 10; i++) {
      final angle = rng.nextDouble() * 2 * pi;
      final dist  = rng.nextDouble() * radius * 0.72;
      canvas.drawCircle(
        Offset(center.dx + cos(angle) * dist, center.dy + sin(angle) * dist),
        1.2 + rng.nextDouble() * 1.5,
        Paint()..color = Colors.white.withOpacity(0.55 * glowOpacity),
      );
    }
  }

  // ── Cracks ────────────────────────────────────────────────────────────────
  void _drawCracks(Canvas canvas, Size size, PlanetPalette p) {
    final paint = Paint()
      ..color       = p.crackColor.withOpacity(crackOpacity)
      ..strokeWidth = 1.2
      ..style       = PaintingStyle.stroke
      ..strokeCap   = StrokeCap.round;

    void drawCrack(List<List<double>> pts) {
      final path = Path()..moveTo(size.width * pts[0][0], size.height * pts[0][1]);
      for (int i = 1; i < pts.length; i++) {
        path.lineTo(size.width * pts[i][0], size.height * pts[i][1]);
      }
      canvas.drawPath(path, paint);
    }

    drawCrack([[0.38, 0.32], [0.48, 0.46], [0.41, 0.60]]);
    drawCrack([[0.58, 0.28], [0.53, 0.42], [0.62, 0.56]]);
    drawCrack([[0.28, 0.52], [0.36, 0.63]]);
    drawCrack([[0.60, 0.48], [0.68, 0.58], [0.62, 0.68]]);
  }

  // ── Clouds ────────────────────────────────────────────────────────────────
  void _drawClouds(Canvas canvas, Size size, Offset center, double radius, PlanetPalette p) {
    final rng = Random(77);
    final cloudPaint = Paint()
      ..color      = Colors.white.withOpacity(0.14 * cloudOpacity)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    for (int i = 0; i < 5; i++) {
      final cx = size.width  * (0.18 + rng.nextDouble() * 0.64);
      final cy = size.height * (0.12 + rng.nextDouble() * 0.45);
      final cr = rng.nextDouble() * 20 + 10;
      if ((Offset(cx, cy) - center).distance > radius * 0.82) continue;
      canvas.drawCircle(Offset(cx,              cy),            cr,        cloudPaint);
      canvas.drawCircle(Offset(cx + cr * 0.65,  cy - cr * 0.1), cr * 0.72, cloudPaint);
      canvas.drawCircle(Offset(cx - cr * 0.55,  cy + cr * 0.1), cr * 0.60, cloudPaint);
    }
  }

  // ── Atmosphere ring ───────────────────────────────────────────────────────
  void _drawAtmosphere(Canvas canvas, Offset center, double radius, PlanetPalette p) {
    canvas.drawCircle(
      center, radius,
      Paint()
        ..style  = PaintingStyle.stroke
        ..strokeWidth = 3
        ..shader = RadialGradient(
          colors: [Colors.transparent, p.accent.withOpacity(0.15 * progress)],
          stops: const [0.85, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  // ── Edge shine ────────────────────────────────────────────────────────────
  void _drawEdgeShine(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(
      center, radius,
      Paint()..shader = RadialGradient(
        center: const Alignment(-0.52, -0.48),
        radius: 0.75,
        colors: [Colors.white.withOpacity(0.22), Colors.transparent],
      ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(PlanetPainter old) =>
      old.progress    != progress    ||
          old.wavePhase   != wavePhase   ||
          old.crackOpacity!= crackOpacity||
          old.cloudOpacity!= cloudOpacity||
          old.glowOpacity != glowOpacity ||
          old.planetType  != planetType;
}