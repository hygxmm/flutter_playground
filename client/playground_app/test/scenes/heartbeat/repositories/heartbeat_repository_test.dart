import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/heartbeat/network/heartbeat_api.dart';
import 'package:flash_im_playground/scenes/heartbeat/repositories/heartbeat_repository.dart';

void main() {
  test('HeartbeatRepository 建连后会转发连接、消息和断开事件', () async {
    final api = _FakeHeartbeatApi(endpoint: 'ws://127.0.0.1:3001/ws');
    final repository = HeartbeatRepository(api: api);
    final events = <HeartbeatRepositoryEvent>[];
    final subscription = repository.events.listen(events.add);

    await repository.connect();
    expect(repository.endpoint, 'ws://127.0.0.1:3001/ws');

    api.session.emitMessage('欢迎连接到 playground WebSocket');
    await pumpEventQueue();

    await api.session.closeFromServer();
    await pumpEventQueue();

    expect(events.map((event) => event.type), <HeartbeatRepositoryEventType>[
      HeartbeatRepositoryEventType.connected,
      HeartbeatRepositoryEventType.messageReceived,
      HeartbeatRepositoryEventType.disconnected,
    ]);
    expect(events[1].message, '欢迎连接到 playground WebSocket');

    await subscription.cancel();
  });

  test('HeartbeatRepository 会把发送和关闭动作委托给底层连接', () async {
    final api = _FakeHeartbeatApi(endpoint: 'ws://127.0.0.1:3001/ws');
    final repository = HeartbeatRepository(api: api);

    await repository.connect();
    await repository.sendMessage('ping');
    await repository.disconnect();

    expect(api.session.sentMessages, <String>['ping']);
    expect(api.session.closeCallCount, 1);
  });
}

class _FakeHeartbeatApi implements HeartbeatApiClient {
  _FakeHeartbeatApi({required this.endpoint});

  @override
  final String endpoint;

  final _FakeHeartbeatSession session = _FakeHeartbeatSession();

  @override
  Future<HeartbeatApiSession> open() async {
    return session;
  }
}

class _FakeHeartbeatSession implements HeartbeatApiSession {
  final StreamController<String> _messages =
      StreamController<String>.broadcast();

  final List<String> sentMessages = <String>[];
  int closeCallCount = 0;

  @override
  Stream<String> get messages => _messages.stream;

  @override
  Future<void> close() async {
    closeCallCount += 1;
    await _messages.close();
  }

  @override
  Future<void> send(String message) async {
    sentMessages.add(message);
  }

  void emitMessage(String message) {
    _messages.add(message);
  }

  Future<void> closeFromServer() {
    return _messages.close();
  }
}
