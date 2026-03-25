import 'dart:async';
import 'dart:io';

import 'package:flash_im_playground/scenes/conversation/network/playground_api_config.dart';
import 'package:flash_im_playground/scenes/heartbeat/network/heartbeat_api.dart';
import 'package:flash_im_playground/scenes/heartbeat/repositories/heartbeat_repository.dart';

Future<void> main() async {
  final config = PlaygroundApiConfig.runtime(
    environmentBaseUrl: 'http://192.168.1.34:3001',
  );

  stdout.writeln('Step 0: 使用 dart:io WebSocket 做基线验证');
  final baselineSocket = await WebSocket.connect(
    'ws://192.168.1.34:3001/ws',
  ).timeout(const Duration(seconds: 3));
  final baselineWelcome = await baselineSocket.first.timeout(
    const Duration(seconds: 3),
  );
  stdout.writeln('baselineWelcome=$baselineWelcome');
  await baselineSocket.close();

  final api = HeartbeatApi(config: config);

  stdout.writeln('Step 1: 验证 HeartbeatApi 直接连接与欢迎语');
  final session = await api.open().timeout(const Duration(seconds: 3));
  final welcomeMessage = await session.messages.first.timeout(
    const Duration(seconds: 3),
  );
  stdout.writeln('welcome=$welcomeMessage');
  await session.close();

  if (welcomeMessage != '欢迎连接到 playground WebSocket') {
    stderr.writeln('欢迎语不符合预期。');
    exitCode = 1;
    return;
  }

  stdout.writeln('Step 2: 验证 HeartbeatRepository 连接与 echo 回包');
  final repository = HeartbeatRepository(api: HeartbeatApi(config: config));
  final events = <HeartbeatRepositoryEvent>[];
  final subscription = repository.events.listen(events.add);

  try {
    await repository.connect().timeout(const Duration(seconds: 3));
    await repository
        .sendMessage('heartbeat ping')
        .timeout(const Duration(seconds: 3));
    await _waitForEvents(events, expectedCount: 3);

    for (final event in events) {
      stdout.writeln(
        'event=${event.type} message=${event.message} error=${event.errorMessage}',
      );
    }

    final passed =
        events.length >= 3 &&
        events[0].type == HeartbeatRepositoryEventType.connected &&
        events[1].message == '欢迎连接到 playground WebSocket' &&
        events[2].message == 'echo: heartbeat ping';

    if (!passed) {
      stderr.writeln('仓储层事件序列不符合预期。');
      exitCode = 1;
      return;
    }

    stdout.writeln('Smoke check passed.');
  } finally {
    await subscription.cancel();
    await repository.disconnect();
  }
}

Future<void> _waitForEvents(
  List<HeartbeatRepositoryEvent> events, {
  required int expectedCount,
}) async {
  final deadline = DateTime.now().add(const Duration(seconds: 3));

  while (events.length < expectedCount) {
    if (DateTime.now().isAfter(deadline)) {
      stderr.writeln('等待事件超时，当前事件数=${events.length}');
      exitCode = 1;
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}
