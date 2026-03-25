import 'package:flutter/material.dart';

import '../entities/update_info.dart';

class AppUpdateDialog extends StatelessWidget {
  const AppUpdateDialog({
    super.key,
    required this.info,
    required this.forceUpdate,
    required this.onConfirm,
    required this.onDismiss,
  });

  final UpdateInfo info;
  final bool forceUpdate;
  final VoidCallback onConfirm;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('app-update-dialog'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF131C2A),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x22FFFFFF)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            info.title,
            style: const TextStyle(
              color: Color(0xFFF8F0E4),
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '最新版本 ${info.latestVersion}',
            style: const TextStyle(color: Color(0xCCE8DDCA), fontSize: 14),
          ),
          const SizedBox(height: 12),
          ...info.releaseNotes.map(
            (note) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '• $note',
                style: const TextStyle(
                  color: Color(0xD8F1E7D4),
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (!forceUpdate)
                TextButton(onPressed: onDismiss, child: const Text('稍后再说')),
              const SizedBox(width: 12),
              FilledButton(onPressed: onConfirm, child: const Text('立即更新')),
            ],
          ),
        ],
      ),
    );
  }
}
