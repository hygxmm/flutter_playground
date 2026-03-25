import '../entities/chat_room_connection_status.dart';
import '../entities/chat_room_message.dart';

class ChatRoomViewState {
  const ChatRoomViewState({
    required this.endpoint,
    required this.status,
    required this.detailMessage,
    required this.messages,
    this.currentUserId,
  });

  factory ChatRoomViewState.initial({required String endpoint}) {
    return ChatRoomViewState(
      endpoint: endpoint,
      status: ChatRoomConnectionStatus.disconnected,
      detailMessage: '尚未连接聊天室',
      messages: const <ChatRoomMessage>[],
    );
  }

  final String endpoint;
  final ChatRoomConnectionStatus status;
  final String detailMessage;
  final List<ChatRoomMessage> messages;
  final String? currentUserId;

  bool get canSend => status == ChatRoomConnectionStatus.connected;

  ChatRoomViewState copyWith({
    String? endpoint,
    ChatRoomConnectionStatus? status,
    String? detailMessage,
    List<ChatRoomMessage>? messages,
    Object? currentUserId = _sentinel,
  }) {
    return ChatRoomViewState(
      endpoint: endpoint ?? this.endpoint,
      status: status ?? this.status,
      detailMessage: detailMessage ?? this.detailMessage,
      messages: messages ?? this.messages,
      currentUserId: currentUserId == _sentinel
          ? this.currentUserId
          : currentUserId as String?,
    );
  }

  static const Object _sentinel = Object();
}
