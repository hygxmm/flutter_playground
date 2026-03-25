import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/fireworks/fireworks_page.dart';
import 'package:flash_im_playground/fireworks/firework_engine.dart';
import 'package:flash_im_playground/fireworks/firework_models.dart';

void main() {
  testWidgets('烟花页点击场景后会记录一场烟花', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FireworksPage()));

    expect(find.text('点击夜空，点燃这一刻'), findsOneWidget);
    expect(find.byKey(const Key('fireworks-scene')), findsOneWidget);
    expect(find.byKey(const Key('fireworks-canvas')), findsOneWidget);

    await tester.tap(find.byKey(const Key('fireworks-scene')));
    await tester.pump();

    expect(find.textContaining('烟花正在绽放'), findsOneWidget);
  });

  test('烟花引擎会生成带阶段与粒子的烟花实体', () {
    final engine = FireworkEngine();
    final show = engine.createShow(
      target: const Offset(120, 180),
      canvasSize: const Size(400, 800),
      seed: 7,
    );

    expect(show.stage, FireworkStage.launch);
    expect(show.burstParticles.length, greaterThanOrEqualTo(14));
    expect(show.emberParticles.length, greaterThan(show.burstParticles.length));
    expect(show.coreFlashRadius, greaterThan(18));
    expect(show.launchDuration, greaterThan(const Duration(milliseconds: 800)));

    final midElapsed = show.launchDuration ~/ 2;
    final curvedMid = engine.currentLaunchPoint(show, midElapsed);
    final linearMid = Offset.lerp(
      show.launchPoint,
      show.target,
      engine.launchProgress(show, midElapsed),
    )!;

    expect(curvedMid.dy, lessThan(linearMid.dy));
  });

  test('烟花在升空结束时立即进入爆炸阶段', () {
    final engine = FireworkEngine();
    final show = engine.createShow(
      target: const Offset(120, 180),
      canvasSize: const Size(400, 800),
      seed: 11,
    );

    expect(engine.resolveStage(show, show.launchDuration), FireworkStage.burst);
  });

  test('烟花在爆炸前不会越过目标点再回落', () {
    final engine = FireworkEngine();
    final show = engine.createShow(
      target: const Offset(160, 220),
      canvasSize: const Size(420, 860),
      seed: 13,
    );

    final nearApex = engine.currentLaunchPoint(
      show,
      _ratio(show.launchDuration, 0.95),
    );
    expect(nearApex.dy, greaterThan(show.target.dy));
  });

  test('烟花升空末段会明显减速', () {
    final engine = FireworkEngine();
    final show = engine.createShow(
      target: const Offset(180, 210),
      canvasSize: const Size(420, 860),
      seed: 17,
    );

    final quarter = engine.currentLaunchPoint(
      show,
      _ratio(show.launchDuration, 0.25),
    );
    final threeQuarter = engine.currentLaunchPoint(
      show,
      _ratio(show.launchDuration, 0.75),
    );
    final firstSegmentDistance = (quarter - show.launchPoint).distance;
    final lastSegmentDistance = (show.target - threeQuarter).distance;

    expect(lastSegmentDistance, lessThan(firstSegmentDistance));
  });
}

Duration _ratio(Duration duration, double factor) {
  return Duration(microseconds: (duration.inMicroseconds * factor).round());
}
