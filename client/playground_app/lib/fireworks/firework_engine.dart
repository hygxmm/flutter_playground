import 'dart:math';
import 'dart:ui';

import 'package:flash_im_playground/fireworks/firework_models.dart';

class FireworkEngine {
  FireworkEngine();

  static const _palettes = [
    FireworkPalette(
      launchColor: Color(0xFFFFD67B),
      burstColors: [Color(0xFFFFE1A8), Color(0xFFF6C15A), Color(0xFFFF8A5B)],
      glowColor: Color(0x66F6C15A),
    ),
    FireworkPalette(
      launchColor: Color(0xFFFFD67B),
      burstColors: [Color(0xFFFFE1A8), Color(0xFFF05B8D), Color(0xFF57D0FF)],
      glowColor: Color(0x55F05B8D),
    ),
    FireworkPalette(
      launchColor: Color(0xFFFFD67B),
      burstColors: [Color(0xFFFFE1A8), Color(0xFFE89C3D), Color(0xFF5CE1E6)],
      glowColor: Color(0x445CE1E6),
    ),
  ];

  FireworkShow createShow({
    required Offset target,
    required Size canvasSize,
    int? seed,
    DateTime? now,
  }) {
    final random = Random(seed);
    final palette = _palettes[random.nextInt(_palettes.length)];
    final burstCount = 16 + random.nextInt(7);
    final emberCount = burstCount + 16 + random.nextInt(12);
    final burstParticles = List<FireworkParticle>.generate(
      burstCount,
      (index) => _createBurstParticle(
        random: random,
        palette: palette,
        index: index,
        count: burstCount,
      ),
    );
    final emberParticles = List<FireworkParticle>.generate(
      emberCount,
      (index) => _createEmberParticle(
        random: random,
        palette: palette,
        index: index,
        count: emberCount,
      ),
    );

    final launchPoint = Offset(
      (target.dx + (random.nextDouble() - 0.5) * 28).clamp(
        32,
        canvasSize.width - 32,
      ),
      canvasSize.height + 36,
    );
    final arcDriftX = (random.nextDouble() - 0.5) * 68;
    final arcHeight = 68 + random.nextDouble() * 54;

    return FireworkShow(
      stage: FireworkStage.launch,
      launchPoint: launchPoint,
      target: target,
      arcHeight: arcHeight,
      arcDriftX: arcDriftX,
      palette: palette,
      burstParticles: burstParticles,
      emberParticles: emberParticles,
      coreFlashRadius: 22 + random.nextDouble() * 9,
      createdAt: now ?? DateTime.now(),
      totalDuration: const Duration(milliseconds: 2500),
      launchDuration: const Duration(milliseconds: 960),
      burstDuration: const Duration(milliseconds: 320),
      emberDuration: const Duration(milliseconds: 760),
    );
  }

  FireworkParticle _createBurstParticle({
    required Random random,
    required FireworkPalette palette,
    required int index,
    required int count,
  }) {
    final baseAngle = (pi * 2 / count) * index;
    final jitter = (random.nextDouble() - 0.5) * 0.14;
    final color =
        palette.burstColors[random.nextInt(palette.burstColors.length)];
    return FireworkParticle(
      angle: baseAngle + jitter,
      speed: 88 + random.nextDouble() * 34,
      drag: 0.86 + random.nextDouble() * 0.1,
      gravityPull: 12 + random.nextDouble() * 10,
      radius: 2.2 + random.nextDouble() * 1.8,
      trailFactor: 0.9 + random.nextDouble() * 0.8,
      color: color,
    );
  }

  FireworkParticle _createEmberParticle({
    required Random random,
    required FireworkPalette palette,
    required int index,
    required int count,
  }) {
    final baseAngle = (pi * 2 / count) * index;
    final jitter = (random.nextDouble() - 0.5) * 0.32;
    final color =
        palette.burstColors[random.nextInt(palette.burstColors.length)];
    return FireworkParticle(
      angle: baseAngle + jitter,
      speed: 34 + random.nextDouble() * 42,
      drag: 0.72 + random.nextDouble() * 0.12,
      gravityPull: 18 + random.nextDouble() * 14,
      radius: 0.9 + random.nextDouble() * 1.5,
      trailFactor: 0.5 + random.nextDouble() * 0.6,
      color: color.withValues(alpha: 0.88),
    );
  }

  FireworkStage resolveStage(FireworkShow show, Duration elapsed) {
    if (elapsed < show.launchDuration) {
      return FireworkStage.launch;
    }
    if (elapsed < show.launchDuration + show.burstDuration) {
      return FireworkStage.burst;
    }
    if (elapsed <
        show.launchDuration + show.burstDuration + show.emberDuration) {
      return FireworkStage.embers;
    }
    return FireworkStage.fade;
  }

  bool isExpired(FireworkShow show, Duration elapsed) {
    return elapsed >= show.totalDuration;
  }

  double launchProgress(FireworkShow show, Duration elapsed) {
    final effectiveElapsed = elapsed.inMicroseconds.clamp(
      0,
      show.launchDuration.inMicroseconds,
    );
    return _easeOutCubic(
      (effectiveElapsed / show.launchDuration.inMicroseconds).clamp(0, 1),
    );
  }

  double burstProgress(FireworkShow show, Duration elapsed) {
    final stageElapsed = elapsed - show.launchDuration;
    return _easeOutCubic(
      (stageElapsed.inMicroseconds / show.burstDuration.inMicroseconds).clamp(
        0,
        1,
      ),
    );
  }

  double emberProgress(FireworkShow show, Duration elapsed) {
    final stageElapsed = elapsed - show.launchDuration - show.burstDuration;
    return (stageElapsed.inMicroseconds / show.emberDuration.inMicroseconds)
        .clamp(0, 1);
  }

  double fadeProgress(FireworkShow show, Duration elapsed) {
    final stageElapsed =
        elapsed - show.launchDuration - show.burstDuration - show.emberDuration;
    final denominator = show.fadeDuration.inMicroseconds <= 0
        ? 1
        : show.fadeDuration.inMicroseconds;
    return (stageElapsed.inMicroseconds / denominator).clamp(0, 1);
  }

  Offset currentLaunchPoint(FireworkShow show, Duration elapsed) {
    final rawProgress =
        ((elapsed.inMicroseconds / show.launchDuration.inMicroseconds).clamp(
          0.0,
          1.0,
        )).toDouble();
    final verticalProgress = launchProgress(show, elapsed);
    final horizontalDrift = sin(pi * rawProgress) * show.arcDriftX * 0.42;
    final lift = show.arcHeight * rawProgress * pow(1 - rawProgress, 3) * 4.0;

    return Offset(
      lerpDouble(show.launchPoint.dx, show.target.dx, rawProgress)! +
          horizontalDrift,
      lerpDouble(show.launchPoint.dy, show.target.dy, verticalProgress)! - lift,
    );
  }

  double burstRadius(FireworkShow show, Duration elapsed) {
    final stage = resolveStage(show, elapsed);
    if (stage == FireworkStage.burst) {
      return 22 + burstProgress(show, elapsed) * 54;
    }
    if (stage == FireworkStage.embers) {
      return 76 + emberProgress(show, elapsed) * 22;
    }
    if (stage == FireworkStage.fade) {
      return 96 + fadeProgress(show, elapsed) * 12;
    }
    return 0;
  }

  Offset particleOffset(
    FireworkParticle particle, {
    required double progress,
    required bool isCooling,
  }) {
    final direction = Offset(cos(particle.angle), sin(particle.angle));
    final lifetime = isCooling ? 1.2 : 0.82;
    final time = progress * lifetime;
    final decayedSpeed =
        particle.speed * (1 - time * (1 - particle.drag)).clamp(0.35, 1.0);
    final travel = decayedSpeed * time;
    final drift = Offset(
      direction.dx * travel,
      direction.dy * travel + particle.gravityPull * time * time,
    );
    return drift;
  }

  Offset smokeDrift(FireworkShow show, double progress) {
    return Offset(show.arcDriftX * 0.14 * (1 - progress), -18 - progress * 54);
  }

  double _easeOutCubic(double value) {
    final inverse = 1 - value;
    return 1 - inverse * inverse * inverse;
  }
}
