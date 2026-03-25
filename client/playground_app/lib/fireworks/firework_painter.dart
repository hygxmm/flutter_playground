import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:flash_im_playground/fireworks/firework_engine.dart';
import 'package:flash_im_playground/fireworks/firework_models.dart';

class FireworkPainter extends CustomPainter {
  const FireworkPainter({
    required this.engine,
    required this.shows,
    required this.now,
  });

  final FireworkEngine engine;
  final List<FireworkShow> shows;
  final DateTime now;

  @override
  void paint(Canvas canvas, Size size) {
    _paintStarField(canvas, size);
    _paintHorizonGlow(canvas, size);

    for (final show in shows) {
      final elapsed = now.difference(show.createdAt);
      final stage = engine.resolveStage(show, elapsed);

      if (stage == FireworkStage.launch) {
        _paintLaunch(canvas, show, elapsed);
      } else if (stage == FireworkStage.burst) {
        _paintBurst(canvas, show, elapsed, isCooling: false);
      } else if (stage == FireworkStage.embers) {
        _paintBurst(canvas, show, elapsed, isCooling: true);
      } else {
        _paintFade(canvas, show, elapsed);
      }
    }
  }

  void _paintStarField(Canvas canvas, Size size) {
    final starPaint = Paint()..style = PaintingStyle.fill;
    final starSpecs = [
      (0.11, 0.12, 1.4, const Color(0x80FFF0D0)),
      (0.18, 0.18, 1.1, const Color(0x55FFFFFF)),
      (0.27, 0.09, 1.8, const Color(0x66F6C15A)),
      (0.36, 0.15, 1.2, const Color(0x4DFFFFFF)),
      (0.48, 0.08, 1.6, const Color(0x55FFFFFF)),
      (0.63, 0.14, 1.3, const Color(0x55FFE1A8)),
      (0.74, 0.1, 1.5, const Color(0x6657D0FF)),
      (0.84, 0.19, 1.2, const Color(0x55FFFFFF)),
      (0.91, 0.13, 1.7, const Color(0x55FFF0D0)),
    ];

    for (final (xFactor, yFactor, radius, color) in starSpecs) {
      starPaint.color = color;
      canvas.drawCircle(
        Offset(size.width * xFactor, size.height * yFactor),
        radius,
        starPaint,
      );
    }
  }

  void _paintHorizonGlow(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      0,
      size.height * 0.72,
      size.width,
      size.height * 0.28,
    );
    final glowPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x00F6C15A), Color(0x22D6872E), Color(0xCC04070D)],
      ).createShader(rect);

    canvas.drawRect(rect, glowPaint);
  }

  void _paintLaunch(Canvas canvas, FireworkShow show, Duration elapsed) {
    final progress = engine.launchProgress(show, elapsed);
    final current = engine.currentLaunchPoint(show, elapsed);
    _paintLaunchSmoke(canvas, show, elapsed, progress, current);
    final trailPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          show.palette.launchColor.withValues(alpha: 0.0),
          show.palette.launchColor.withValues(alpha: 0.24),
          show.palette.launchColor.withValues(alpha: 0.92),
        ],
      ).createShader(Rect.fromPoints(show.launchPoint, current))
      ..strokeWidth = lerpDouble(1.5, 3.6, progress)!
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(show.launchPoint, current, trailPaint);

    final headPaint = Paint()
      ..color = show.palette.launchColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(current, lerpDouble(4, 6.5, progress)!, headPaint);

    final corePaint = Paint()..color = const Color(0xFFFFF6DE);
    canvas.drawCircle(current, 2.2, corePaint);
  }

  void _paintBurst(
    Canvas canvas,
    FireworkShow show,
    Duration elapsed, {
    required bool isCooling,
  }) {
    final progress = isCooling
        ? engine.emberProgress(show, elapsed)
        : engine.burstProgress(show, elapsed);
    final glowRadius =
        engine.burstRadius(show, elapsed) * (isCooling ? 0.82 : 1.0);
    _paintCoreFlash(canvas, show, progress, isCooling: isCooling);
    _paintGlow(canvas, show, glowRadius, isCooling: isCooling);
    if (isCooling) {
      _paintParticleLayer(
        canvas,
        show: show,
        particles: show.emberParticles,
        progress: progress,
        isCooling: true,
        opacityScale: 0.88,
      );
      return;
    }

    _paintParticleLayer(
      canvas,
      show: show,
      particles: show.burstParticles,
      progress: progress,
      isCooling: false,
      opacityScale: 1.0,
    );
  }

  void _paintFade(Canvas canvas, FireworkShow show, Duration elapsed) {
    final progress = engine.fadeProgress(show, elapsed);
    _paintBurstSmoke(canvas, show, progress, alphaScale: 0.36);
    final fadePaint = Paint()
      ..color = show.palette.glowColor.withValues(alpha: (1 - progress) * 0.16)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
    canvas.drawCircle(show.target, 36 + progress * 18, fadePaint);
  }

  void _paintLaunchSmoke(
    Canvas canvas,
    FireworkShow show,
    Duration elapsed,
    double progress,
    Offset current,
  ) {
    final smokePaint = Paint()
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
    final samples = 6;

    for (var index = 1; index <= samples; index++) {
      final t = index / samples;
      final samplePoint = Offset.lerp(current, show.launchPoint, t)!;
      final radius = 6 + t * 7;
      final alpha = ((1 - progress) * 0.09) + t * 0.02;
      smokePaint.color = const Color(0xFFB8C0CA).withValues(alpha: alpha);
      canvas.drawCircle(
        samplePoint.translate(show.arcDriftX * 0.01 * t, -index * 2.0),
        radius,
        smokePaint,
      );
    }
  }

  void _paintCoreFlash(
    Canvas canvas,
    FireworkShow show,
    double progress, {
    required bool isCooling,
  }) {
    final flashAlpha = isCooling
        ? (0.22 * (1 - progress))
        : (0.92 - progress * 0.58);
    final flashPaint = Paint()
      ..color = const Color(
        0xFFFFF7E2,
      ).withValues(alpha: flashAlpha.clamp(0.0, 1.0))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    final flashRadius = isCooling
        ? show.coreFlashRadius * (0.42 + (1 - progress) * 0.24)
        : show.coreFlashRadius * (0.36 + (1 - progress) * 0.48);
    canvas.drawCircle(show.target, flashRadius, flashPaint);
  }

  void _paintGlow(
    Canvas canvas,
    FireworkShow show,
    double glowRadius, {
    required bool isCooling,
  }) {
    final glowPaint = Paint()
      ..color = show.palette.glowColor.withValues(
        alpha: isCooling ? 0.12 : 0.24,
      )
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28);
    canvas.drawCircle(show.target, glowRadius, glowPaint);
    _paintBurstSmoke(
      canvas,
      show,
      isCooling ? progressProxy(glowRadius, 120) : 0.0,
      alphaScale: isCooling ? 0.18 : 0.12,
    );
  }

  void _paintParticleLayer(
    Canvas canvas, {
    required FireworkShow show,
    required List<FireworkParticle> particles,
    required double progress,
    required bool isCooling,
    required double opacityScale,
  }) {
    final particlePaint = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final sparklePaint = Paint()..style = PaintingStyle.fill;

    for (final particle in particles) {
      final direction = Offset(cos(particle.angle), sin(particle.angle));
      final offset = engine.particleOffset(
        particle,
        progress: progress.clamp(0.0, 1.0),
        isCooling: isCooling,
      );
      final endPoint = show.target + offset;
      final tailLength =
          (isCooling ? 6.0 : 11.0) * particle.trailFactor + progress * 10;
      final startPoint = endPoint - direction * tailLength;
      final alphaBase = isCooling
          ? (0.72 - progress * 0.46)
          : (0.94 - progress * 0.34);
      final alpha = (alphaBase * opacityScale).clamp(0.08, 0.98);

      particlePaint
        ..color = particle.color.withValues(alpha: alpha)
        ..strokeWidth = isCooling ? particle.radius * 0.78 : particle.radius;
      canvas.drawLine(startPoint, endPoint, particlePaint);

      sparklePaint.color = particle.color.withValues(
        alpha: (alpha * (isCooling ? 0.58 : 0.88)).clamp(0.08, 0.92),
      );
      canvas.drawCircle(
        endPoint,
        isCooling ? particle.radius * 0.74 : particle.radius * 0.96,
        sparklePaint,
      );
    }
  }

  void _paintBurstSmoke(
    Canvas canvas,
    FireworkShow show,
    double progress, {
    required double alphaScale,
  }) {
    final smokePaint = Paint()
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);

    for (var index = 0; index < 4; index++) {
      final localProgress = (progress + index * 0.08).clamp(0.0, 1.0);
      final drift = engine.smokeDrift(show, localProgress);
      smokePaint.color = const Color(
        0xFFC3CBD2,
      ).withValues(alpha: (0.13 - localProgress * 0.08) * alphaScale);
      canvas.drawCircle(
        show.target.translate(
          drift.dx + index * 6.0 - 9,
          drift.dy - index * 4.0,
        ),
        11 + localProgress * 14 + index * 2.6,
        smokePaint,
      );
    }
  }

  double progressProxy(double value, double max) =>
      (value / max).clamp(0.0, 1.0);

  @override
  bool shouldRepaint(covariant FireworkPainter oldDelegate) {
    return oldDelegate.shows != shows || oldDelegate.now != now;
  }
}
