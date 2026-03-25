import 'package:flutter/material.dart';

import '../controller/app_update_view_state.dart';

class DownloadProgressPanel extends StatelessWidget {
  const DownloadProgressPanel({super.key, required this.state});

  final AppUpdateViewState state;

  @override
  Widget build(BuildContext context) {
    if (state.status != AppUpdateStatus.downloading &&
        state.status != AppUpdateStatus.awaitingInstallPermission &&
        state.status != AppUpdateStatus.installLaunching &&
        state.status != AppUpdateStatus.completed &&
        state.status != AppUpdateStatus.error &&
        state.status != AppUpdateStatus.storeLaunching) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0x26131D2B),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x22FFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _titleFor(state.status),
            style: const TextStyle(
              color: Color(0xFFF8F0E4),
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          if (state.status == AppUpdateStatus.downloading)
            const LinearProgressIndicator(minHeight: 6),
          if (state.status == AppUpdateStatus.downloading)
            const SizedBox(height: 12),
          Text(
            state.message ?? '等待下一步动作…',
            style: const TextStyle(
              color: Color(0xCCE8DDCA),
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  String _titleFor(AppUpdateStatus status) {
    return switch (status) {
      AppUpdateStatus.storeLaunching => '正在打开应用商店',
      AppUpdateStatus.downloading => '正在下载 APK',
      AppUpdateStatus.awaitingInstallPermission => '需要安装权限',
      AppUpdateStatus.installLaunching => '正在拉起安装器',
      AppUpdateStatus.completed => '更新动作已触发',
      AppUpdateStatus.error => '更新失败',
      _ => '更新状态',
    };
  }
}
