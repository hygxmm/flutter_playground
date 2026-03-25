import 'dart:async';

import 'package:flutter/foundation.dart';

import '../entities/chat_room_connection_status.dart';
import '../entities/chat_room_message.dart';
import '../repositories/chat_room_repository.dart';
import 'chat_room_view_state.dart';

class ChatRoomController extends ChangeNotifier {
  ChatRoomController({
    required ChatRoomRepositoryClient repository,
    this.heartbeatInterval = const Duration(seconds: 15),
    this.reconnectDelay = const Duration(seconds: 2),
  }) : _repository = repository,
       _state = ChatRoomViewState.initial(endpoint: repository.endpoint) {
    _subscription = _repository.events.listen(_handleRepositoryEvent);
  }

  final ChatRoomRepositoryClient _repository;
  final Duration heartbeatInterval;
  final Duration reconnectDelay;

  late final StreamSubscription<ChatRoomRepositoryEvent> _subscription;

  ChatRoomViewState _state;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  bool _manualDisconnect = false;
  bool _disposed = false;
  int _reconnectAttempt = 0;

  ChatRoomViewState get state => _state;

  Future<void> start() async {
    _manualDisconnect = false;
    _reconnectTimer?.cancel();
    _setState(
      status: _reconnectAttempt > 0
          ? ChatRoomConnectionStatus.reconnecting
          : ChatRoomConnectionStatus.connecting,
      detailMessage: _reconnectAttempt > 0 ? '正在重新连接聊天室…' : '正在连接聊天室…',
    );

    try {
      await _repository.connect();
    } catch (error) {
      _handleUnexpectedDisconnect(errorMessage: error.toString());
    }
  }

  Future<void> disconnect() async {
    _manualDisconnect = true;
    _reconnectAttempt = 0;
    _reconnectTimer?.cancel();
    _heartbeatTimer?.cancel();
    await _repository.disconnect();
    _setState(
      status: ChatRoomConnectionStatus.disconnected,
      detailMessage: '聊天室连接已断开',
    );
  }

  Future<void> sendMessage(String content) async {
    final normalizedContent = content.trim();
    if (normalizedContent.isEmpty || !_state.canSend) {
      return;
    }

    await _repository.sendMessage(normalizedContent);
  }

  @override
  void dispose() {
    _disposed = true;
    _heartbeatTimer?.cancel();
    _reconnectTimer?.cancel();
    unawaited(_subscription.cancel());
    unawaited(_repository.disconnect());
    super.dispose();
  }

  void _handleRepositoryEvent(ChatRoomRepositoryEvent event) {
    switch (event.type) {
      case ChatRoomRepositoryEventType.authenticating:
        _setState(
          status: ChatRoomConnectionStatus.authenticating,
          detailMessage: '正在校验登录身份…',
        );
        return;
      case ChatRoomRepositoryEventType.authenticated:
        _reconnectAttempt = 0;
        _startHeartbeat();
        _setState(
          status: ChatRoomConnectionStatus.connected,
          detailMessage: '聊天室已连接',
          currentUserId: event.userId,
        );
        return;
      case ChatRoomRepositoryEventType.authFailed:
        _heartbeatTimer?.cancel();
        _setState(
          status: ChatRoomConnectionStatus.disconnected,
          detailMessage: event.reason ?? '聊天室鉴权失败',
        );
        return;
      case ChatRoomRepositoryEventType.messageReceived:
      case ChatRoomRepositoryEventType.systemNotice:
        if (event.message != null) {
          _appendMessage(event.message!);
        }
        return;
      case ChatRoomRepositoryEventType.disconnected:
        _heartbeatTimer?.cancel();
        if (_manualDisconnect) {
          _setState(
            status: ChatRoomConnectionStatus.disconnected,
            detailMessage: '聊天室连接已断开',
          );
          return;
        }

        _handleUnexpectedDisconnect(errorMessage: event.errorMessage);
    }
  }

  void _handleUnexpectedDisconnect({String? errorMessage}) {
    _setState(
      status: ChatRoomConnectionStatus.disconnected,
      detailMessage: errorMessage == null ? '聊天室连接已断开' : '连接异常断开：$errorMessage',
    );
    _scheduleReconnect();
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(heartbeatInterval, (_) {
      if (_disposed || _manualDisconnect || !_state.canSend) {
        return;
      }

      unawaited(_repository.sendPing());
    });
  }

  void _scheduleReconnect() {
    if (_manualDisconnect || _disposed) {
      return;
    }

    _reconnectTimer?.cancel();
    _reconnectAttempt += 1;
    _reconnectTimer = Timer(reconnectDelay, () {
      if (_manualDisconnect || _disposed) {
        return;
      }

      unawaited(start());
    });
  }

  void _appendMessage(ChatRoomMessage message) {
    final messages = List<ChatRoomMessage>.of(_state.messages)..add(message);
    _setState(messages: messages);
  }

  void _setState({
    ChatRoomConnectionStatus? status,
    String? detailMessage,
    List<ChatRoomMessage>? messages,
    Object? currentUserId = _sentinel,
  }) {
    _state = _state.copyWith(
      status: status,
      detailMessage: detailMessage,
      messages: messages,
      currentUserId: currentUserId,
    );
    notifyListeners();
  }

  static const Object _sentinel = Object();
}
