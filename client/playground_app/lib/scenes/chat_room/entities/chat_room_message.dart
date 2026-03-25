enum ChatRoomMessageType { chat, system }

class ChatRoomMessage {
  const ChatRoomMessage({
    required this.id,
    required this.type,
    required this.userId,
    required this.nickname,
    required this.content,
    required this.sentAt,
  });

  const ChatRoomMessage.chat({
    required String id,
    required String userId,
    required String nickname,
    required String content,
    required DateTime sentAt,
  }) : this(
         id: id,
         type: ChatRoomMessageType.chat,
         userId: userId,
         nickname: nickname,
         content: content,
         sentAt: sentAt,
       );

  const ChatRoomMessage.system({
    required String id,
    required String content,
    required DateTime sentAt,
  }) : this(
         id: id,
         type: ChatRoomMessageType.system,
         userId: 'system',
         nickname: '系统',
         content: content,
         sentAt: sentAt,
       );

  final String id;
  final ChatRoomMessageType type;
  final String userId;
  final String nickname;
  final String content;
  final DateTime sentAt;

  bool isSelf(String? currentUserId) {
    return type == ChatRoomMessageType.chat &&
        currentUserId != null &&
        currentUserId == userId;
  }
}
