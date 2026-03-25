import 'package:flutter/material.dart';

import 'package:flash_im_playground/fireworks/fireworks_scene.dart';

class FireworksPage extends StatelessWidget {
  const FireworksPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0A1322), Color(0xFF030508)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton.filledTonal(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      color: const Color(0xFFF5E7C7),
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0x33101927),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Fireworks Show',
                      style: TextStyle(
                        color: Color(0x99F5E7C7),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.6,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  width: 96,
                  height: 2,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFE1A8), Color(0x00FFE1A8)],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  '点击夜空，点燃这一刻',
                  style: TextStyle(
                    color: Color(0xFFF8F0E4),
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    height: 1.08,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '每一次点击都会先升空，再炸开成主束火花和细碎余烬。'
                  '现在这版已经把粒子层次重新做过，画面会更像真正的烟花。',
                  style: TextStyle(
                    color: Color(0xCFE8DDCA),
                    fontSize: 15,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 22),
                const Expanded(child: FireworksScene()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
