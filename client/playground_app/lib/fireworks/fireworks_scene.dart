import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'package:flash_im_playground/fireworks/firework_engine.dart';
import 'package:flash_im_playground/fireworks/firework_models.dart';
import 'package:flash_im_playground/fireworks/firework_painter.dart';

class FireworksScene extends StatefulWidget {
  const FireworksScene({super.key});

  @override
  State<FireworksScene> createState() => _FireworksSceneState();
}

class _FireworksSceneState extends State<FireworksScene>
    with SingleTickerProviderStateMixin {
  final FireworkEngine _engine = FireworkEngine();
  final List<FireworkShow> _shows = <FireworkShow>[];
  late final Ticker _ticker;
  int _tapCount = 0;
  DateTime _frameNow = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_handleTick);
  }

  void _handleTick(Duration elapsed) {
    if (!mounted) {
      return;
    }

    final now = DateTime.now();
    _shows.removeWhere(
      (show) => _engine.isExpired(show, now.difference(show.createdAt)),
    );

    if (_shows.isEmpty) {
      _ticker.stop();
    }

    setState(() {
      _frameNow = now;
    });
  }

  void _launchShow(TapDownDetails details, Size canvasSize) {
    final target = Offset(
      details.localPosition.dx.clamp(24, canvasSize.width - 24),
      details.localPosition.dy.clamp(60, canvasSize.height - 120),
    );

    setState(() {
      _tapCount++;
      _shows.add(_engine.createShow(target: target, canvasSize: canvasSize));
      _frameNow = DateTime.now();
    });

    if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final canvasSize = Size(constraints.maxWidth, constraints.maxHeight);

        return GestureDetector(
          key: const Key('fireworks-scene'),
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => _launchShow(details, canvasSize),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0A1527), Color(0xFF05070D)],
              ),
              border: Border.all(color: const Color(0x1AFFFFFF)),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    key: const Key('fireworks-canvas'),
                    painter: FireworkPainter(
                      engine: _engine,
                      shows: List<FireworkShow>.unmodifiable(_shows),
                      now: _frameNow,
                    ),
                  ),
                ),
                const _SceneGlow(
                  alignment: Alignment.topCenter,
                  color: Color(0x22F6C15A),
                  size: 260,
                ),
                const _SceneGlow(
                  alignment: Alignment.topRight,
                  color: Color(0x22F05B8D),
                  size: 160,
                ),
                const _SceneGlow(
                  alignment: Alignment.centerLeft,
                  color: Color(0x224BD8FF),
                  size: 180,
                ),
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0x55101A27),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0x18FFFFFF)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Text(
                          _tapCount == 0
                              ? '点击任意位置，让第一束烟花升空'
                              : '烟花正在绽放：$_tapCount',
                          style: const TextStyle(
                            color: Color(0xFFF4EAD9),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SceneGlow extends StatelessWidget {
  const _SceneGlow({
    required this.alignment,
    required this.color,
    required this.size,
  });

  final Alignment alignment;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, Colors.transparent]),
        ),
      ),
    );
  }
}
