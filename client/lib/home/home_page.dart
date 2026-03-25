import 'package:flutter/material.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0A1323), Color(0xFF05070D)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const _GlowOrb(
              alignment: Alignment.topCenter,
              color: Color(0x33F6C15A),
              size: 260,
            ),
            const _GlowOrb(
              alignment: Alignment.topLeft,
              color: Color(0x22F05B8D),
              size: 220,
            ),
            const _GlowOrb(
              alignment: Alignment.topRight,
              color: Color(0x224BD8FF),
              size: 240,
            ),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 32,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0x52101927),
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(color: const Color(0x22FFFFFF)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x55000000),
                            blurRadius: 40,
                            offset: Offset(0, 24),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 36,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'FLASH IM',
                              style: TextStyle(
                                color: Color(0xFFECC574),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 4,
                              ),
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              '环境终于就绪，\n准备开始正式开发。',
                              style: TextStyle(
                                color: Color(0xFFF7F0E4),
                                fontSize: 42,
                                fontWeight: FontWeight.w700,
                                height: 1.06,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Container(
                              width: 84,
                              height: 2,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFFE2A6),
                                    Color(0x00FFE2A6),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              '正式产品保持聚焦，游乐场能力独立演进。'
                              '现在的产品壳已经就绪，可以继续推进真实功能。',
                              style: TextStyle(
                                color: Color(0xCDE5D9C7),
                                fontSize: 16,
                                height: 1.65,
                              ),
                            ),
                            const SizedBox(height: 28),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: const [
                                _Badge(label: '产品壳稳定'),
                                _Badge(label: '游乐场隔离'),
                                _Badge(label: '准备进入开发'),
                              ],
                            ),
                            const SizedBox(height: 36),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 18,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x22131D2B),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: const Color(0x22FFFFFF),
                                ),
                              ),
                              child: const Text(
                                '正式产品不再内置演练入口。\n需要体验烟花秀或其他实验功能，请在 playground_app 中运行。',
                                style: TextStyle(
                                  color: Color(0xD8F1E7D4),
                                  fontSize: 15,
                                  height: 1.6,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              '这样可以保证正式打包产物不夹带游乐场代码和入口。',
                              style: TextStyle(
                                color: Color(0x99E8DDCA),
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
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
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0x33131D2B),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x22FFFFFF)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xD8F1E7D4),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({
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
