import 'package:flutter/material.dart';

import '../entities/heartbeat_log_entry.dart';

class HeartbeatLogTile extends StatelessWidget {
  const HeartbeatLogTile({super.key, required this.entry});

  final HeartbeatLogEntry entry;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      title: Text(_label(entry.type)),
      subtitle: Text(entry.message),
      trailing: Text(_timeLabel(entry.timestamp)),
    );
  }

  String _label(HeartbeatLogEntryType type) {
    switch (type) {
      case HeartbeatLogEntryType.system:
        return '系统事件';
      case HeartbeatLogEntryType.outgoing:
        return '客户端发送';
      case HeartbeatLogEntryType.incoming:
        return '服务端消息';
    }
  }

  String _timeLabel(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    final second = value.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }
}
