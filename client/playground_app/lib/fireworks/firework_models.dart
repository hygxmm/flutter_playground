import 'dart:ui';

enum FireworkStage { launch, burst, embers, fade }

class FireworkParticle {
  const FireworkParticle({
    required this.angle,
    required this.speed,
    required this.drag,
    required this.gravityPull,
    required this.radius,
    required this.trailFactor,
    required this.color,
  });

  final double angle;
  final double speed;
  final double drag;
  final double gravityPull;
  final double radius;
  final double trailFactor;
  final Color color;
}

class FireworkPalette {
  const FireworkPalette({
    required this.launchColor,
    required this.burstColors,
    required this.glowColor,
  });

  final Color launchColor;
  final List<Color> burstColors;
  final Color glowColor;
}

class FireworkShow {
  const FireworkShow({
    required this.stage,
    required this.launchPoint,
    required this.target,
    required this.arcHeight,
    required this.arcDriftX,
    required this.palette,
    required this.burstParticles,
    required this.emberParticles,
    required this.coreFlashRadius,
    required this.createdAt,
    required this.totalDuration,
    required this.launchDuration,
    required this.burstDuration,
    required this.emberDuration,
  });

  final FireworkStage stage;
  final Offset launchPoint;
  final Offset target;
  final double arcHeight;
  final double arcDriftX;
  final FireworkPalette palette;
  final List<FireworkParticle> burstParticles;
  final List<FireworkParticle> emberParticles;
  final double coreFlashRadius;
  final DateTime createdAt;
  final Duration totalDuration;
  final Duration launchDuration;
  final Duration burstDuration;
  final Duration emberDuration;

  Duration get fadeDuration =>
      totalDuration - launchDuration - burstDuration - emberDuration;
}
