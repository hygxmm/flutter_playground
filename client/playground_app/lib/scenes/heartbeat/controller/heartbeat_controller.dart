import 'dart:async';

import 'package:flutter/foundation.dart';

import '../entities/heartbeat_connection_status.dart';
import '../entities/heartbeat_log_entry.dart';
import '../repositories/heartbeat_repository.dart';
import 'heartbeat_view_state.dart';

class HeartbeatController extends ChangeNotifier {
  HeartbeatController({
    required HeartbeatRepositoryClient repository,
    this.reconnectDelay = const Duration(seconds: 2),
  }) : _repository = repository,
       _state = HeartbeatViewState.initial(endpoint: repository.endpoint) {
    _subscription = _repository.events.listen(_handleRepositoryEvent);
  }

  final HeartbeatRepositoryClient _repository;
  final Duration reconnectDelay;

  late final StreamSubscription<HeartbeatRepositoryEvent> _subscription;

  HeartbeatViewState _state;
  Timer? _reconnectTimer;
  bool _manualDisconnect = false;
  bool _disposed = false;
  int _reconnectAttempt = 0;

  HeartbeatViewState get state => _state;

  Future<void> start() async {
    _manualDisconnect = false;
    _reconnectTimer?.cancel();
    _setState(
      status: HeartbeatConnectionStatus.connecting,
      detailMessage: _reconnectAttempt > 0
          ? '正在尝试重新连接（第 $_reconnectAttempt 次）'
          : '正在建立连接…',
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
    await _repository.disconnect();
    _appendLog(HeartbeatLogEntryType.system, '连接已手动断开');
    _setState(
      status: HeartbeatConnectionStatus.disconnected,
      detailMessage: '连接已断开',
    );
  }

  Future<void> sendMessage(String message) async {
    final normalizedMessage = message.trim();
    if (normalizedMessage.isEmpty || !_state.canSend) {
      return;
    }

    await _repository.sendMessage(normalizedMessage);
    _appendLog(HeartbeatLogEntryType.outgoing, normalizedMessage);
  }

  void clearLogs() {
    _setState(logs: const <HeartbeatLogEntry>[]);
  }

  @override
  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    unawaited(_subscription.cancel());
    unawaited(_repository.disconnect());
    super.dispose();
  }

  void _handleRepositoryEvent(HeartbeatRepositoryEvent event) {
    switch (event.type) {
      case HeartbeatRepositoryEventType.connected:
        _reconnectAttempt = 0;
        _appendLog(HeartbeatLogEntryType.system, '连接已建立');
        _setState(
          status: HeartbeatConnectionStatus.connected,
          detailMessage: '连接已建立',
        );
        return;
      case HeartbeatRepositoryEventType.messageReceived:
        if (event.message != null) {
          _appendLog(HeartbeatLogEntryType.incoming, event.message!);
        }
        return;
      case HeartbeatRepositoryEventType.disconnected:
        if (_manualDisconnect) {
          _setState(
            status: HeartbeatConnectionStatus.disconnected,
            detailMessage: '连接已断开',
          );
          return;
        }

        _handleUnexpectedDisconnect(errorMessage: event.errorMessage);
    }
  }

  void _handleUnexpectedDisconnect({String? errorMessage}) {
    _appendLog(
      HeartbeatLogEntryType.system,
      errorMessage == null ? '连接已断开' : '连接异常断开：$errorMessage',
    );
    _setState(
      status: HeartbeatConnectionStatus.disconnected,
      detailMessage: errorMessage == null ? '连接已断开' : '连接已断开：$errorMessage',
    );
    _scheduleReconnect();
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

      _appendLog(
        HeartbeatLogEntryType.system,
        '正在尝试重新连接（第 $_reconnectAttempt 次）',
      );
      unawaited(start());
    });
  }

  void _appendLog(HeartbeatLogEntryType type, String message) {
    final logs = List<HeartbeatLogEntry>.of(_state.logs)
      ..add(
        HeartbeatLogEntry(
          type: type,
          message: message,
          timestamp: DateTime.now(),
        ),
      );
    _setState(logs: logs);
  }

  void _setState({
    HeartbeatConnectionStatus? status,
    String? detailMessage,
    List<HeartbeatLogEntry>? logs,
  }) {
    _state = _state.copyWith(
      status: status,
      detailMessage: detailMessage,
      logs: logs,
    );
    notifyListeners();
  }
}
