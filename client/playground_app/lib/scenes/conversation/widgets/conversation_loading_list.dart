import 'package:flutter/material.dart';

class ConversationLoadingList extends StatefulWidget {
  const ConversationLoadingList({super.key});

  @override
  State<ConversationLoadingList> createState() =>
      _ConversationLoadingListState();
}

class _ConversationLoadingListState extends State<ConversationLoadingList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(-1.4 + (_controller.value * 2.4), 0),
              end: Alignment(-0.4 + (_controller.value * 2.4), 0),
              colors: const [
                Color(0xFFF2F2F2),
                Color(0xFFE8E8E8),
                Color(0xFFF2F2F2),
              ],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: ListView.separated(
        key: const Key('conversation-skeleton-list'),
        itemCount: 9,
        separatorBuilder: (_, _) => const Divider(
          height: 1,
          indent: 86,
          thickness: 0.6,
          color: Color(0xFFF1F1F1),
        ),
        itemBuilder: (_, _) => const _ConversationSkeletonItem(),
      ),
    );
  }
}

class _ConversationSkeletonItem extends StatelessWidget {
  const _ConversationSkeletonItem();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFFF2F2F2),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 18,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F2F2),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Container(
                      width: 54,
                      height: 12,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2F2F2),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                FractionallySizedBox(
                  widthFactor: 0.78,
                  child: Container(
                    height: 14,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F2F2),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
