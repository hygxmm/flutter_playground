import 'package:flutter/material.dart';

import '../../chat_room/entities/chat_room_message.dart';

class ImChatMessageBubble extends StatelessWidget {
  const ImChatMessageBubble({
    super.key,
    required this.message,
    required this.isSelf,
  });

  final ChatRoomMessage message;
  final bool isSelf;

  @override
  Widget build(BuildContext context) {
    if (message.type == ChatRoomMessageType.system) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFE7E7E7),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            message.content,
            style: const TextStyle(fontSize: 12, color: Color(0xFF666666)),
          ),
        ),
      );
    }

    final bubbleColor = isSelf ? const Color(0xFF95EC69) : Colors.white;
    final alignment = isSelf ? Alignment.centerRight : Alignment.centerLeft;
    final crossAxis = isSelf
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start;

    return Align(
      alignment: alignment,
      child: Column(
        crossAxisAlignment: crossAxis,
        children: [
          if (!isSelf)
            Padding(
              padding: const EdgeInsets.only(left: 12, bottom: 4),
              child: Text(
                message.nickname,
                style: const TextStyle(fontSize: 12, color: Color(0xFF7A7A7A)),
              ),
            ),
          Container(
            constraints: const BoxConstraints(maxWidth: 280),
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0F000000),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              message.content,
              style: const TextStyle(
                fontSize: 16,
                height: 1.35,
                color: Color(0xFF111111),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
