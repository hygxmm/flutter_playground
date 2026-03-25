enum HeartbeatLogEntryType { system, outgoing, incoming }

class HeartbeatLogEntry {
  const HeartbeatLogEntry({
    required this.type,
    required this.message,
    required this.timestamp,
  });

  final HeartbeatLogEntryType type;
  final String message;
  final DateTime timestamp;
}
