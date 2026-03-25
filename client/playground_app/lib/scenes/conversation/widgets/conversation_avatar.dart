import 'package:flutter/material.dart';

class ConversationAvatar extends StatelessWidget {
  const ConversationAvatar({super.key, required this.title});

  final String title;

  bool get _isGroup => title.contains('群');

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFFF2F2F2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: _isGroup
          ? const _GroupAvatarGrid()
          : _SingleAvatarGlyph(title: title),
    );
  }
}

class _GroupAvatarGrid extends StatelessWidget {
  const _GroupAvatarGrid();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(7),
      child: GridView.count(
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 3,
        crossAxisSpacing: 3,
        children: List.generate(4, _buildCell),
      ),
    );
  }

  Widget _buildCell(int index) {
    final colors = <Color>[
      const Color(0xFFD7E6FF),
      const Color(0xFFFFE3C3),
      const Color(0xFFD7F4E4),
      const Color(0xFFF1DBFF),
    ];

    return Container(
      decoration: BoxDecoration(
        color: colors[index],
        borderRadius: BorderRadius.circular(7),
      ),
    );
  }
}

class _SingleAvatarGlyph extends StatelessWidget {
  const _SingleAvatarGlyph({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7ED6A7), Color(0xFF62A8F7)],
        ),
      ),
      child: Center(
        child: Text(
          title.characters.first,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
