import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/heartbeat/page/heartbeat_page.dart';
import 'package:flash_im_playground/scenes/heartbeat/repositories/heartbeat_repository.dart';

void main() {
  testWidgets('心跳通信页能展示连接状态并渲染日志面板', (tester) async {
    final repository = _PageFakeHeartbeatRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: HeartbeatPage(
          repository: repository,
          reconnectDelay: const Duration(milliseconds: 20),
        ),
      ),
    );

    expect(find.text('心跳通信'), findsOneWidget);
    expect(find.text('连接中'), findsOneWidget);
    expect(find.byKey(const Key('heartbeat-log-list')), findsOneWidget);

    repository.emit(const HeartbeatRepositoryEvent.connected());
    repository.emit(
      const HeartbeatRepositoryEvent.messageReceived(
        '欢迎连接到 playground WebSocket',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('已连接'), findsOneWidget);
    expect(find.byKey(const Key('heartbeat-log-list')), findsOneWidget);
  });

  testWidgets('心跳通信页在已连接后允许发送消息', (tester) async {
    final repository = _PageFakeHeartbeatRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: HeartbeatPage(
          repository: repository,
          reconnectDelay: const Duration(milliseconds: 20),
        ),
      ),
    );

    repository.emit(const HeartbeatRepositoryEvent.connected());
    await tester.pump();

    await tester.enterText(
      find.byKey(const Key('heartbeat-message-input')),
      'ping',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('heartbeat-send-button')));
    await tester.pumpAndSettle();

    expect(repository.sentMessages, <String>['ping']);
    expect(find.byKey(const Key('heartbeat-log-list')), findsOneWidget);
  });
}

class _PageFakeHeartbeatRepository implements HeartbeatRepositoryClient {
  final StreamController<HeartbeatRepositoryEvent> _controller =
      StreamController<HeartbeatRepositoryEvent>.broadcast(sync: true);

  final List<String> sentMessages = <String>[];

  @override
  String get endpoint => 'ws://127.0.0.1:3001/ws';

  @override
  Stream<HeartbeatRepositoryEvent> get events => _controller.stream;

  @override
  Future<void> connect() async {}

  @override
  Future<void> disconnect() async {}

  void emit(HeartbeatRepositoryEvent event) {
    _controller.add(event);
  }

  @override
  Future<void> sendMessage(String message) async {
    sentMessages.add(message);
  }
}
