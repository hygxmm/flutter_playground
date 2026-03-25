import 'package:flutter/material.dart';

import '../../chat_room/controller/chat_room_controller.dart';
import '../../chat_room/entities/chat_room_connection_status.dart';
import 'im_chat_message_bubble.dart';

class ImChatRoomPage extends StatefulWidget {
  const ImChatRoomPage({super.key, required this.controller});

  final ChatRoomController controller;

  @override
  State<ImChatRoomPage> createState() => _ImChatRoomPageState();
}

class _ImChatRoomPageState extends State<ImChatRoomPage> {
  late final TextEditingController _messageController;

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _handleSend() async {
    await widget.controller.sendMessage(_messageController.text);
    _messageController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        return Scaffold(
          backgroundColor: const Color(0xFFEDEDED),
          appBar: AppBar(
            backgroundColor: const Color(0xFFF7F7F7),
            foregroundColor: const Color(0xFF111111),
            elevation: 0,
            scrolledUnderElevation: 0,
            title: const Text('聊天室'),
          ),
          body: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                color: const Color(0xFFF7F7F7),
                child: Row(
                  children: [
                    Icon(
                      _resolveStatusIcon(state.status),
                      size: 16,
                      color: const Color(0xFF07C160),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.detailMessage,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF666666),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                  itemCount: state.messages.length,
                  itemBuilder: (context, index) {
                    final message = state.messages[index];
                    return ImChatMessageBubble(
                      message: message,
                      isSelf: message.isSelf(state.currentUserId),
                    );
                  },
                ),
              ),
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF7F7F7),
                    border: Border(top: BorderSide(color: Color(0xFFD9D9D9))),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextField(
                            controller: _messageController,
                            minLines: 1,
                            maxLines: 4,
                            decoration: const InputDecoration(
                              hintText: '发一条消息到公共聊天室',
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: state.canSend ? _handleSend : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF07C160),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                        ),
                        child: const Text('发送'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  IconData _resolveStatusIcon(ChatRoomConnectionStatus status) {
    return switch (status) {
      ChatRoomConnectionStatus.connected => Icons.wifi_rounded,
      ChatRoomConnectionStatus.authenticating => Icons.verified_user_rounded,
      ChatRoomConnectionStatus.reconnecting => Icons.refresh_rounded,
      ChatRoomConnectionStatus.connecting => Icons.link_rounded,
      ChatRoomConnectionStatus.disconnected => Icons.portable_wifi_off_rounded,
    };
  }
}
