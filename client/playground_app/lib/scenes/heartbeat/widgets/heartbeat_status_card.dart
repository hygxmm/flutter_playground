import 'package:flutter/material.dart';

import '../controller/heartbeat_view_state.dart';

class HeartbeatStatusCard extends StatelessWidget {
  const HeartbeatStatusCard({super.key, required this.state});

  final HeartbeatViewState state;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '连接状态',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              _statusLabel(state.status),
              key: const Key('heartbeat-status-label'),
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              state.detailMessage ?? '等待建立连接',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            SelectableText(
              state.endpoint,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.65),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _statusLabel(HeartbeatViewStatus status) {
    switch (status) {
      case HeartbeatViewStatus.connecting:
        return '连接中';
      case HeartbeatViewStatus.connected:
        return '已连接';
      case HeartbeatViewStatus.disconnected:
        return '已断开';
    }
  }
}
