import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/heartbeat/controller/heartbeat_controller.dart';
import 'package:flash_im_playground/scenes/heartbeat/controller/heartbeat_view_state.dart';
import 'package:flash_im_playground/scenes/heartbeat/entities/heartbeat_log_entry.dart';
import 'package:flash_im_playground/scenes/heartbeat/repositories/heartbeat_repository.dart';

void main() {
  test('HeartbeatController 启动后先进入连接中，收到连接事件后进入已连接', () async {
    final repository = _FakeHeartbeatRepository();
    final controller = HeartbeatController(
      repository: repository,
      reconnectDelay: const Duration(milliseconds: 20),
    );

    final startFuture = controller.start();

    expect(controller.state.status, HeartbeatViewStatus.connecting);
    expect(repository.connectCallCount, 1);

    repository.emit(const HeartbeatRepositoryEvent.connected());
    await startFuture;

    expect(controller.state.status, HeartbeatViewStatus.connected);
    expect(controller.state.logs.last.type, HeartbeatLogEntryType.system);
    expect(controller.state.logs.last.message, contains('连接已建立'));
  });

  test('HeartbeatController 手动断开后保持已断开且不自动重连', () async {
    final repository = _FakeHeartbeatRepository();
    final controller = HeartbeatController(
      repository: repository,
      reconnectDelay: const Duration(milliseconds: 20),
    );

    await controller.start();
    repository.emit(const HeartbeatRepositoryEvent.connected());

    await controller.disconnect();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(controller.state.status, HeartbeatViewStatus.disconnected);
    expect(repository.connectCallCount, 1);
    expect(repository.disconnectCallCount, 1);
  });

  test('HeartbeatController 异常断开后会自动重连', () async {
    final repository = _FakeHeartbeatRepository();
    final controller = HeartbeatController(
      repository: repository,
      reconnectDelay: const Duration(milliseconds: 20),
    );

    await controller.start();
    repository.emit(const HeartbeatRepositoryEvent.connected());
    repository.emit(
      const HeartbeatRepositoryEvent.disconnected(
        errorMessage: 'socket closed',
      ),
    );

    expect(controller.state.status, HeartbeatViewStatus.disconnected);

    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(repository.connectCallCount, 2);
    expect(controller.state.status, HeartbeatViewStatus.connecting);
    expect(controller.state.detailMessage, contains('正在尝试重新连接'));
  });

  test('HeartbeatController 发送消息和接收消息都会追加日志', () async {
    final repository = _FakeHeartbeatRepository();
    final controller = HeartbeatController(
      repository: repository,
      reconnectDelay: const Duration(milliseconds: 20),
    );

    await controller.start();
    repository.emit(const HeartbeatRepositoryEvent.connected());

    await controller.sendMessage('ping');
    repository.emit(
      const HeartbeatRepositoryEvent.messageReceived('echo: ping'),
    );

    expect(repository.sentMessages, <String>['ping']);
    expect(
      controller.state.logs.map((entry) => entry.type),
      containsAll(<HeartbeatLogEntryType>[
        HeartbeatLogEntryType.outgoing,
        HeartbeatLogEntryType.incoming,
      ]),
    );
  });
}

class _FakeHeartbeatRepository implements HeartbeatRepositoryClient {
  final StreamController<HeartbeatRepositoryEvent> _events =
      StreamController<HeartbeatRepositoryEvent>.broadcast(sync: true);

  final List<String> sentMessages = <String>[];

  int connectCallCount = 0;
  int disconnectCallCount = 0;

  @override
  String get endpoint => 'ws://127.0.0.1:3001/ws';

  @override
  Stream<HeartbeatRepositoryEvent> get events => _events.stream;

  @override
  Future<void> connect() async {
    connectCallCount += 1;
  }

  @override
  Future<void> disconnect() async {
    disconnectCallCount += 1;
    emit(const HeartbeatRepositoryEvent.disconnected());
  }

  void emit(HeartbeatRepositoryEvent event) {
    _events.add(event);
  }

  @override
  Future<void> sendMessage(String message) async {
    sentMessages.add(message);
  }
}
