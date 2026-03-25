import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/auth/services/auth_token_store.dart';
import 'package:flash_im_playground/scenes/chat_room/entities/chat_room_message.dart';
import 'package:flash_im_playground/scenes/chat_room/repositories/chat_room_repository.dart';
import 'package:flash_im_playground/scenes/chat_room/network/chat_room_api.dart';

void main() {
  test('ChatRoomRepository 连接后先发送 AUTH 并在收到 AUTH_OK 后进入已认证', () async {
    final session = _FakeChatRoomApiSession();
    final repository = ChatRoomRepository(
      api: _FakeChatRoomApi(session),
      tokenStore: _FakeAuthTokenStore(token: 'jwt-token'),
    );
    final events = <ChatRoomRepositoryEvent>[];
    final subscription = repository.events.listen(events.add);

    await repository.connect();

    expect(session.sentMessages, hasLength(1));
    expect(session.sentMessages.single, contains('"type":"AUTH"'));
    expect(session.sentMessages.single, contains('"token":"jwt-token"'));
    expect(events.first.type, ChatRoomRepositoryEventType.authenticating);

    session.emitIncoming('{"type":"AUTH_OK","userId":"user-1"}');
    await pumpEventQueue();

    expect(events.last.type, ChatRoomRepositoryEventType.authenticated);
    expect(events.last.userId, 'user-1');

    await subscription.cancel();
  });

  test('ChatRoomRepository 能解析聊天室广播消息', () async {
    final session = _FakeChatRoomApiSession();
    final repository = ChatRoomRepository(
      api: _FakeChatRoomApi(session),
      tokenStore: _FakeAuthTokenStore(token: 'jwt-token'),
    );
    final completer = Completer<ChatRoomMessage>();

    final subscription = repository.events.listen((event) {
      if (event.type == ChatRoomRepositoryEventType.messageReceived) {
        completer.complete(event.message);
      }
    });

    await repository.connect();
    session.emitIncoming('{"type":"AUTH_OK","userId":"user-1"}');
    session.emitIncoming(
      '{"type":"CHAT_MESSAGE","messageId":"message-9","userId":"user-2","nickname":"夜航","content":"hello room","sentAt":1710000000}',
    );

    final message = await completer.future;

    expect(message.id, 'message-9');
    expect(message.userId, 'user-2');
    expect(message.nickname, '夜航');
    expect(message.content, 'hello room');

    await subscription.cancel();
  });

  test('ChatRoomRepository 在连接关闭时发出 disconnected 事件', () async {
    final session = _FakeChatRoomApiSession();
    final repository = ChatRoomRepository(
      api: _FakeChatRoomApi(session),
      tokenStore: _FakeAuthTokenStore(token: 'jwt-token'),
    );
    final events = <ChatRoomRepositoryEvent>[];
    final subscription = repository.events.listen(events.add);

    await repository.connect();
    session.closeIncoming();
    await pumpEventQueue();

    expect(
      events.any(
        (event) => event.type == ChatRoomRepositoryEventType.disconnected,
      ),
      isTrue,
    );

    await subscription.cancel();
  });
}

class _FakeChatRoomApi implements ChatRoomApiClient {
  _FakeChatRoomApi(this.session);

  final _FakeChatRoomApiSession session;

  @override
  String get endpoint => 'ws://127.0.0.1:7000/chat_room/ws';

  @override
  Future<ChatRoomApiSession> open() async => session;
}

class _FakeChatRoomApiSession implements ChatRoomApiSession {
  final StreamController<String> _messages =
      StreamController<String>.broadcast();
  final List<String> sentMessages = <String>[];

  @override
  Stream<String> get messages => _messages.stream;

  void emitIncoming(String message) {
    _messages.add(message);
  }

  void closeIncoming() {
    _messages.close();
  }

  @override
  Future<void> close() async {
    await _messages.close();
  }

  @override
  Future<void> send(String message) async {
    sentMessages.add(message);
  }
}

class _FakeAuthTokenStore implements AuthTokenStore {
  _FakeAuthTokenStore({this.token});

  final String? token;

  @override
  Future<void> clearToken() async {}

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String token) async {}
}
