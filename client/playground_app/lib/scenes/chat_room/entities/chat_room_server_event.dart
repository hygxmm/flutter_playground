import 'chat_room_message.dart';

enum ChatRoomServerEventType {
  authOk,
  authFail,
  pong,
  chatMessage,
  systemNotice,
}

class ChatRoomServerEvent {
  const ChatRoomServerEvent._({
    required this.type,
    this.userId,
    this.reason,
    this.timestamp,
    this.message,
  });

  const ChatRoomServerEvent.authOk({required String userId})
    : this._(type: ChatRoomServerEventType.authOk, userId: userId);

  const ChatRoomServerEvent.authFail({required String reason})
    : this._(type: ChatRoomServerEventType.authFail, reason: reason);

  const ChatRoomServerEvent.pong({required int timestamp})
    : this._(type: ChatRoomServerEventType.pong, timestamp: timestamp);

  const ChatRoomServerEvent.chatMessage({required ChatRoomMessage message})
    : this._(type: ChatRoomServerEventType.chatMessage, message: message);

  const ChatRoomServerEvent.systemNotice({required ChatRoomMessage message})
    : this._(type: ChatRoomServerEventType.systemNotice, message: message);

  final ChatRoomServerEventType type;
  final String? userId;
  final String? reason;
  final int? timestamp;
  final ChatRoomMessage? message;

  factory ChatRoomServerEvent.fromJson(Map<String, dynamic> json) {
    final type = json['type'];
    if (type is! String || type.isEmpty) {
      throw const FormatException('聊天室服务端消息缺少 type。');
    }

    switch (type) {
      case 'AUTH_OK':
        return ChatRoomServerEvent.authOk(userId: _readString(json, 'userId'));
      case 'AUTH_FAIL':
        return ChatRoomServerEvent.authFail(
          reason: _readString(json, 'reason'),
        );
      case 'PONG':
        return ChatRoomServerEvent.pong(timestamp: _readInt(json, 'timestamp'));
      case 'CHAT_MESSAGE':
        return ChatRoomServerEvent.chatMessage(
          message: ChatRoomMessage.chat(
            id: _readString(json, 'messageId'),
            userId: _readString(json, 'userId'),
            nickname: _readString(json, 'nickname'),
            content: _readString(json, 'content'),
            sentAt: DateTime.fromMillisecondsSinceEpoch(
              _readInt(json, 'sentAt') * 1000,
            ),
          ),
        );
      case 'SYSTEM_NOTICE':
        return ChatRoomServerEvent.systemNotice(
          message: ChatRoomMessage.system(
            id: 'system-${DateTime.now().microsecondsSinceEpoch}',
            content: _readString(json, 'content'),
            sentAt: DateTime.now(),
          ),
        );
    }

    throw FormatException('未知聊天室服务端消息类型: $type');
  }

  static int _readInt(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is int) {
      return value;
    }

    throw FormatException('聊天室服务端消息字段 $key 必须是 int。');
  }

  static String _readString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String && value.isNotEmpty) {
      return value;
    }

    throw FormatException('聊天室服务端消息字段 $key 必须是非空字符串。');
  }
}
