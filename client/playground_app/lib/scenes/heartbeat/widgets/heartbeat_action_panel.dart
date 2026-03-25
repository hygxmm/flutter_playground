import 'package:flutter/material.dart';

import '../controller/heartbeat_view_state.dart';

class HeartbeatActionPanel extends StatelessWidget {
  const HeartbeatActionPanel({
    super.key,
    required this.state,
    required this.textController,
    required this.onConnect,
    required this.onDisconnect,
    required this.onSend,
    required this.onClearLogs,
  });

  final HeartbeatViewState state;
  final TextEditingController textController;
  final VoidCallback onConnect;
  final VoidCallback onDisconnect;
  final VoidCallback onSend;
  final VoidCallback onClearLogs;

  @override
  Widget build(BuildContext context) {
    final hasMessage = textController.text.trim().isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '操作面板',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton(
                  onPressed: state.status == HeartbeatViewStatus.disconnected
                      ? onConnect
                      : onDisconnect,
                  child: Text(
                    state.status == HeartbeatViewStatus.disconnected
                        ? '连接'
                        : '断开',
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: onClearLogs,
                  child: const Text('清空日志'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('heartbeat-message-input'),
              controller: textController,
              minLines: 1,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: '发送文本消息',
                hintText: '例如：ping',
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                key: const Key('heartbeat-send-button'),
                onPressed: state.canSend && hasMessage ? onSend : null,
                child: const Text('发送消息'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
