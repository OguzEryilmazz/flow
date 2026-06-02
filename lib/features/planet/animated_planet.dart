
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/planet_theme.dart';
import '../../shared/widgets/planet_painter.dart';

class AnimatedPlanet extends StatefulWidget {
  final double progress;
  final double size;
  final PlanetType planetType;

  const AnimatedPlanet({
    super.key,
    required this.progress,
    required this.size,
    this.planetType = PlanetType.earth,
  });

  @override
  State<AnimatedPlanet> createState() => _AnimatedPlanetState();
}

class _AnimatedPlanetState extends State<AnimatedPlanet>
    with TickerProviderStateMixin {

  late final AnimationController _waveCtrl;

  // Gezegen tipi değişince smooth geçiş için
  late AnimationController _typeTransCtrl;
  PlanetType _fromType = PlanetType.earth;
  PlanetType _toType   = PlanetType.earth;

  @override
  void initState() {
    super.initState();
    _fromType = widget.planetType;
    _toType   = widget.planetType;

    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    _typeTransCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..value = 1.0;
  }

  @override
  void didUpdateWidget(AnimatedPlanet old) {
    super.didUpdateWidget(old);
    if (old.planetType != widget.planetType) {
      _fromType = old.planetType;
      _toType   = widget.planetType;
      _typeTransCtrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    _typeTransCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_waveCtrl, _typeTransCtrl]),
      builder: (_, __) {
        final t = _typeTransCtrl.value;

        // Geçiş sırasında scale + fade efekti
        final scale   = t < 0.5 ? (1.0 - t * 0.12) : (0.88 + (t - 0.5) * 0.24);
        final useType = t < 0.5 ? _fromType : _toType;

        return Transform.scale(
          scale: scale,
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: CustomPaint(
              painter: PlanetPainter(
                progress:     widget.progress,
                wavePhase:    _waveCtrl.value * math.pi * 2,
                crackOpacity: widget.progress < 0.30
                    ? (1.0 - widget.progress / 0.30).clamp(0.0, 1.0)
                    : 0.0,
                cloudOpacity: widget.progress > 0.60
                    ? ((widget.progress - 0.60) / 0.40).clamp(0.0, 1.0)
                    : 0.0,
                glowOpacity:  widget.progress > 0.75
                    ? ((widget.progress - 0.75) / 0.25).clamp(0.0, 1.0)
                    : 0.0,
                planetType:   useType,
              ),
            ),
          ),
        );
      },
    );
  }
}