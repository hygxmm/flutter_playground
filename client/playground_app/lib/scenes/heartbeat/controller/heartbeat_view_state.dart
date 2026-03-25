import '../entities/heartbeat_connection_status.dart';
import '../entities/heartbeat_log_entry.dart';

typedef HeartbeatViewStatus = HeartbeatConnectionStatus;

class HeartbeatViewState {
  const HeartbeatViewState({
    required this.status,
    required this.endpoint,
    required this.logs,
    this.detailMessage,
  });

  const HeartbeatViewState.initial({required String endpoint})
    : this(
        status: HeartbeatConnectionStatus.disconnected,
        endpoint: endpoint,
        logs: const <HeartbeatLogEntry>[],
      );

  final HeartbeatConnectionStatus status;
  final String endpoint;
  final String? detailMessage;
  final List<HeartbeatLogEntry> logs;

  bool get canSend => status == HeartbeatConnectionStatus.connected;

  HeartbeatViewState copyWith({
    HeartbeatConnectionStatus? status,
    String? endpoint,
    String? detailMessage,
    List<HeartbeatLogEntry>? logs,
    bool clearDetailMessage = false,
  }) {
    return HeartbeatViewState(
      status: status ?? this.status,
      endpoint: endpoint ?? this.endpoint,
      detailMessage: clearDetailMessage
          ? null
          : (detailMessage ?? this.detailMessage),
      logs: logs ?? this.logs,
    );
  }
}
