import 'dart:async';
import 'dart:convert';

import '../../auth/services/auth_token_store.dart';
import '../entities/chat_room_message.dart';
import '../entities/chat_room_server_event.dart';
import '../network/chat_room_api.dart';

enum ChatRoomRepositoryEventType {
  authenticating,
  authenticated,
  authFailed,
  messageReceived,
  systemNotice,
  disconnected,
}

class ChatRoomRepositoryEvent {
  const ChatRoomRepositoryEvent._({
    required this.type,
    this.userId,
    this.reason,
    this.message,
    this.errorMessage,
  });

  const ChatRoomRepositoryEvent.authenticating()
    : this._(type: ChatRoomRepositoryEventType.authenticating);

  const ChatRoomRepositoryEvent.authenticated({required String userId})
    : this._(type: ChatRoomRepositoryEventType.authenticated, userId: userId);

  const ChatRoomRepositoryEvent.authFailed({required String reason})
    : this._(type: ChatRoomRepositoryEventType.authFailed, reason: reason);

  const ChatRoomRepositoryEvent.messageReceived(ChatRoomMessage message)
    : this._(
        type: ChatRoomRepositoryEventType.messageReceived,
        message: message,
      );

  const ChatRoomRepositoryEvent.systemNotice(ChatRoomMessage message)
    : this._(type: ChatRoomRepositoryEventType.systemNotice, message: message);

  const ChatRoomRepositoryEvent.disconnected({String? errorMessage})
    : this._(
        type: ChatRoomRepositoryEventType.disconnected,
        errorMessage: errorMessage,
      );

  final ChatRoomRepositoryEventType type;
  final String? userId;
  final String? reason;
  final ChatRoomMessage? message;
  final String? errorMessage;
}

abstract class ChatRoomRepositoryClient {
  String get endpoint;

  Stream<ChatRoomRepositoryEvent> get events;

  Future<void> connect();

  Future<void> disconnect();

  Future<void> sendMessage(String content);

  Future<void> sendPing();
}

class ChatRoomRepository implements ChatRoomRepositoryClient {
  ChatRoomRepository({
    required ChatRoomApiClient api,
    required AuthTokenStore tokenStore,
  }) : _api = api,
       _tokenStore = tokenStore;

  final ChatRoomApiClient _api;
  final AuthTokenStore _tokenStore;
  final StreamController<ChatRoomRepositoryEvent> _events =
      StreamController<ChatRoomRepositoryEvent>.broadcast();

  StreamSubscription<String>? _messageSubscription;
  ChatRoomApiSession? _session;

  @override
  String get endpoint => _api.endpoint;

  @override
  Stream<ChatRoomRepositoryEvent> get events => _events.stream;

  @override
  Future<void> connect() async {
    await _disposeCurrentConnection(closeSession: true);

    final token = (await _tokenStore.readToken())?.trim();
    if (token == null || token.isEmpty) {
      throw StateError('JWT 不存在，无法建立聊天室连接。');
    }

    final session = await _api.open();
    _session = session;
    _messageSubscription = session.messages.listen(
      _handleIncomingMessage,
      onError: (Object error, StackTrace stackTrace) {
        _events.add(
          ChatRoomRepositoryEvent.disconnected(errorMessage: error.toString()),
        );
      },
      onDone: () {
        _events.add(const ChatRoomRepositoryEvent.disconnected());
      },
      cancelOnError: false,
    );

    _events.add(const ChatRoomRepositoryEvent.authenticating());
    await session.send(
      jsonEncode(<String, dynamic>{'type': 'AUTH', 'token': token}),
    );
  }

  @override
  Future<void> disconnect() async {
    await _disposeCurrentConnection(closeSession: true);
  }

  @override
  Future<void> sendMessage(String content) async {
    final session = _requireSession();
    await session.send(
      jsonEncode(<String, dynamic>{'type': 'CHAT_SEND', 'content': content}),
    );
  }

  @override
  Future<void> sendPing() async {
    final session = _requireSession();
    await session.send(
      jsonEncode(<String, dynamic>{
        'type': 'PING',
        'timestamp': DateTime.now().millisecondsSinceEpoch ~/ 1000,
      }),
    );
  }

  void _handleIncomingMessage(String rawMessage) {
    final dynamic decoded = jsonDecode(rawMessage);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('聊天室服务端响应根节点必须是 Map。');
    }

    final event = ChatRoomServerEvent.fromJson(decoded);
    switch (event.type) {
      case ChatRoomServerEventType.authOk:
        _events.add(
          ChatRoomRepositoryEvent.authenticated(userId: event.userId!),
        );
        return;
      case ChatRoomServerEventType.authFail:
        _events.add(ChatRoomRepositoryEvent.authFailed(reason: event.reason!));
        return;
      case ChatRoomServerEventType.pong:
        return;
      case ChatRoomServerEventType.chatMessage:
        _events.add(ChatRoomRepositoryEvent.messageReceived(event.message!));
        return;
      case ChatRoomServerEventType.systemNotice:
        _events.add(ChatRoomRepositoryEvent.systemNotice(event.message!));
    }
  }

  Future<void> _disposeCurrentConnection({required bool closeSession}) async {
    final session = _session;
    _session = null;

    await _messageSubscription?.cancel();
    _messageSubscription = null;

    if (closeSession && session != null) {
      await session.close();
    }
  }

  ChatRoomApiSession _requireSession() {
    final session = _session;
    if (session == null) {
      throw StateError('聊天室 WebSocket 尚未建立连接。');
    }

    return session;
  }
}
