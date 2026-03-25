import 'package:flutter/material.dart';

import '../entities/heartbeat_log_entry.dart';
import 'heartbeat_log_tile.dart';

class HeartbeatLogPanel extends StatelessWidget {
  const HeartbeatLogPanel({super.key, required this.logs});

  final List<HeartbeatLogEntry> logs;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              '通信日志',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: KeyedSubtree(
              key: const Key('heartbeat-log-list'),
              child: logs.isEmpty
                  ? const Center(child: Text('暂无日志'))
                  : ListView.separated(
                      itemCount: logs.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        return HeartbeatLogTile(entry: logs[index]);
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
