import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/conversation/network/playground_api_config.dart';
import 'package:flash_im_playground/scenes/heartbeat/network/heartbeat_api.dart';
import 'package:flash_im_playground/scenes/heartbeat/repositories/heartbeat_repository.dart';

const bool _runHeartbeatLiveTest = bool.fromEnvironment(
  'RUN_HEARTBEAT_LIVE_TEST',
);
const String _heartbeatLiveBaseUrl = String.fromEnvironment(
  'HEARTBEAT_LIVE_BASE_URL',
  defaultValue: PlaygroundApiConfig.defaultBaseUrl,
);

void main() {
  test('HeartbeatApi 能连接真实 WebSocket 并收到欢迎消息', () async {
    final api = HeartbeatApi(
      config: PlaygroundApiConfig.runtime(
        environmentBaseUrl: _heartbeatLiveBaseUrl,
      ),
    );
    final session = await api.open();

    addTearDown(session.close);

    final welcomeMessage = await session.messages.first.timeout(
      const Duration(seconds: 3),
    );

    expect(welcomeMessage, '欢迎连接到 playground WebSocket');
  }, skip: !_runHeartbeatLiveTest);

  test(
    'HeartbeatRepository 能连接真实 WebSocket 并收到 echo 回包',
    () async {
      final repository = HeartbeatRepository(
        api: HeartbeatApi(
          config: PlaygroundApiConfig.runtime(
            environmentBaseUrl: _heartbeatLiveBaseUrl,
          ),
        ),
      );
      final events = <HeartbeatRepositoryEvent>[];
      final subscription = repository.events.listen(events.add);

      addTearDown(() async {
        await subscription.cancel();
        await repository.disconnect();
      });

      await repository.connect();
      await repository.sendMessage('heartbeat ping');

      await _waitForEvents(events, expectedCount: 3);

      expect(events[0].type, HeartbeatRepositoryEventType.connected);
      expect(events[1].type, HeartbeatRepositoryEventType.messageReceived);
      expect(events[1].message, '欢迎连接到 playground WebSocket');
      expect(events[2].type, HeartbeatRepositoryEventType.messageReceived);
      expect(events[2].message, 'echo: heartbeat ping');
    },
    skip: !_runHeartbeatLiveTest,
  );
}

Future<void> _waitForEvents(
  List<HeartbeatRepositoryEvent> events, {
  required int expectedCount,
}) async {
  final deadline = DateTime.now().add(const Duration(seconds: 3));
  while (events.length < expectedCount) {
    if (DateTime.now().isAfter(deadline)) {
      fail('等待真实 WebSocket 事件超时，当前仅收到 ${events.length} 条事件。');
    }

    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}
