import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/chat_room/controller/chat_room_controller.dart';
import 'package:flash_im_playground/scenes/chat_room/entities/chat_room_connection_status.dart';
import 'package:flash_im_playground/scenes/chat_room/entities/chat_room_message.dart';
import 'package:flash_im_playground/scenes/chat_room/repositories/chat_room_repository.dart';

void main() {
  test('ChatRoomController 启动后经历连接中、认证中并进入已连接', () async {
    final repository = _FakeChatRoomRepository();
    final controller = ChatRoomController(
      repository: repository,
      heartbeatInterval: const Duration(milliseconds: 20),
      reconnectDelay: const Duration(milliseconds: 20),
    );

    final startFuture = controller.start();
    expect(controller.state.status, ChatRoomConnectionStatus.connecting);

    repository.emit(const ChatRoomRepositoryEvent.authenticating());
    await pumpEventQueue();
    expect(controller.state.status, ChatRoomConnectionStatus.authenticating);

    repository.emit(
      const ChatRoomRepositoryEvent.authenticated(userId: 'user-1'),
    );
    await startFuture;

    expect(controller.state.status, ChatRoomConnectionStatus.connected);
    expect(controller.state.currentUserId, 'user-1');
  });

  test('ChatRoomController 收到消息后追加到消息列表', () async {
    final repository = _FakeChatRoomRepository();
    final controller = ChatRoomController(
      repository: repository,
      heartbeatInterval: const Duration(milliseconds: 20),
      reconnectDelay: const Duration(milliseconds: 20),
    );

    await controller.start();
    repository.emit(
      const ChatRoomRepositoryEvent.authenticated(userId: 'user-1'),
    );

    repository.emit(
      ChatRoomRepositoryEvent.messageReceived(
        ChatRoomMessage.chat(
          id: 'message-1',
          userId: 'user-2',
          nickname: '夜航',
          content: 'hello room',
          sentAt: DateTime.fromMillisecondsSinceEpoch(1710000000000),
        ),
      ),
    );
    await pumpEventQueue();

    expect(controller.state.messages, hasLength(1));
    expect(controller.state.messages.single.content, 'hello room');
    expect(controller.state.messages.single.isSelf('user-1'), isFalse);
  });

  test('ChatRoomController 异常断开后会自动重连', () async {
    final repository = _FakeChatRoomRepository();
    final controller = ChatRoomController(
      repository: repository,
      heartbeatInterval: const Duration(milliseconds: 20),
      reconnectDelay: const Duration(milliseconds: 20),
    );

    await controller.start();
    repository.emit(
      const ChatRoomRepositoryEvent.authenticated(userId: 'user-1'),
    );
    repository.emit(
      const ChatRoomRepositoryEvent.disconnected(errorMessage: 'socket closed'),
    );

    expect(controller.state.status, ChatRoomConnectionStatus.disconnected);

    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(repository.connectCallCount, 2);
    expect(controller.state.status, ChatRoomConnectionStatus.reconnecting);
  });

  test('ChatRoomController 已连接时发送消息并定时发送心跳', () async {
    final repository = _FakeChatRoomRepository();
    final controller = ChatRoomController(
      repository: repository,
      heartbeatInterval: const Duration(milliseconds: 20),
      reconnectDelay: const Duration(milliseconds: 20),
    );

    await controller.start();
    repository.emit(
      const ChatRoomRepositoryEvent.authenticated(userId: 'user-1'),
    );
    await pumpEventQueue();

    await controller.sendMessage('  hello room  ');
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(repository.sentMessages, contains('hello room'));
    expect(repository.pingCallCount, greaterThanOrEqualTo(1));
  });
}

class _FakeChatRoomRepository implements ChatRoomRepositoryClient {
  final StreamController<ChatRoomRepositoryEvent> _events =
      StreamController<ChatRoomRepositoryEvent>.broadcast(sync: true);

  final List<String> sentMessages = <String>[];
  int connectCallCount = 0;
  int disconnectCallCount = 0;
  int pingCallCount = 0;

  @override
  String get endpoint => 'ws://127.0.0.1:7000/chat_room/ws';

  @override
  Stream<ChatRoomRepositoryEvent> get events => _events.stream;

  @override
  Future<void> connect() async {
    connectCallCount += 1;
  }

  @override
  Future<void> disconnect() async {
    disconnectCallCount += 1;
  }

  void emit(ChatRoomRepositoryEvent event) {
    _events.add(event);
  }

  @override
  Future<void> sendMessage(String content) async {
    sentMessages.add(content);
  }

  @override
  Future<void> sendPing() async {
    pingCallCount += 1;
  }
}
