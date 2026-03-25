import 'dart:async';

import '../network/heartbeat_api.dart';

enum HeartbeatRepositoryEventType { connected, messageReceived, disconnected }

class HeartbeatRepositoryEvent {
  const HeartbeatRepositoryEvent._({
    required this.type,
    this.message,
    this.errorMessage,
  });

  const HeartbeatRepositoryEvent.connected()
    : this._(type: HeartbeatRepositoryEventType.connected);

  const HeartbeatRepositoryEvent.messageReceived(String message)
    : this._(
        type: HeartbeatRepositoryEventType.messageReceived,
        message: message,
      );

  const HeartbeatRepositoryEvent.disconnected({String? errorMessage})
    : this._(
        type: HeartbeatRepositoryEventType.disconnected,
        errorMessage: errorMessage,
      );

  final HeartbeatRepositoryEventType type;
  final String? message;
  final String? errorMessage;
}

abstract class HeartbeatRepositoryClient {
  String get endpoint;

  Stream<HeartbeatRepositoryEvent> get events;

  Future<void> connect();

  Future<void> disconnect();

  Future<void> sendMessage(String message);
}

class HeartbeatRepository implements HeartbeatRepositoryClient {
  HeartbeatRepository({required HeartbeatApiClient api}) : _api = api;

  final HeartbeatApiClient _api;
  final StreamController<HeartbeatRepositoryEvent> _events =
      StreamController<HeartbeatRepositoryEvent>.broadcast();

  StreamSubscription<String>? _messageSubscription;
  HeartbeatApiSession? _session;

  @override
  String get endpoint => _api.endpoint;

  @override
  Stream<HeartbeatRepositoryEvent> get events => _events.stream;

  @override
  Future<void> connect() async {
    await _disposeCurrentConnection(closeSession: true);

    final session = await _api.open();
    _session = session;
    _messageSubscription = session.messages.listen(
      (message) {
        _events.add(HeartbeatRepositoryEvent.messageReceived(message));
      },
      onError: (Object error, StackTrace stackTrace) {
        _events.add(
          HeartbeatRepositoryEvent.disconnected(errorMessage: error.toString()),
        );
      },
      onDone: () {
        _events.add(const HeartbeatRepositoryEvent.disconnected());
      },
      cancelOnError: false,
    );

    _events.add(const HeartbeatRepositoryEvent.connected());
  }

  @override
  Future<void> disconnect() async {
    await _disposeCurrentConnection(closeSession: true);
  }

  @override
  Future<void> sendMessage(String message) async {
    final session = _session;
    if (session == null) {
      throw StateError('WebSocket 尚未建立连接。');
    }

    await session.send(message);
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
}
