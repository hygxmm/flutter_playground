import 'package:flutter/material.dart';

import '../controller/app_update_view_state.dart';
import '../entities/update_device_context.dart';

class AppUpdateStatusCard extends StatelessWidget {
  const AppUpdateStatusCard({
    super.key,
    required this.state,
    required this.onCheckUpdate,
  });

  final AppUpdateViewState state;
  final Future<void> Function() onCheckUpdate;

  @override
  Widget build(BuildContext context) {
    final device = state.device;
    final platformLabel = device == null
        ? '--'
        : _platformLabel(device.platform);
    final brandLabel = device == null ? '--' : device.brand.key;
    final versionLabel = device == null ? '--' : device.currentVersion;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF131C2A),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0x22FFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '运行环境',
            style: TextStyle(
              color: Color(0xFFECC574),
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 2.4,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '平台：$platformLabel\n品牌：$brandLabel\n当前版本：$versionLabel',
            style: const TextStyle(
              color: Color(0xFFF8F0E4),
              fontSize: 16,
              height: 1.7,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _statusMessage(state),
            style: const TextStyle(color: Color(0xCCE8DDCA), fontSize: 14),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: state.status == AppUpdateStatus.checking
                ? null
                : onCheckUpdate,
            child: const Text('检查更新'),
          ),
        ],
      ),
    );
  }

  String _platformLabel(UpdatePlatform platform) {
    return switch (platform) {
      UpdatePlatform.ios => 'iOS',
      UpdatePlatform.android => 'Android',
      UpdatePlatform.harmonyos => 'HarmonyOS',
    };
  }

  String _statusMessage(AppUpdateViewState state) {
    return switch (state.status) {
      AppUpdateStatus.loading => '正在读取设备信息…',
      AppUpdateStatus.idle => '准备就绪，可以发起更新检查。',
      AppUpdateStatus.checking => '正在向服务端请求更新策略…',
      AppUpdateStatus.upToDate => '当前已经是最新版本。',
      AppUpdateStatus.optionalUpdate => '发现可选更新。',
      AppUpdateStatus.requiredUpdate => '发现强制更新，需要先完成升级。',
      AppUpdateStatus.storeLaunching => state.message ?? '正在打开应用商店…',
      AppUpdateStatus.downloading => state.message ?? '正在下载更新包…',
      AppUpdateStatus.awaitingInstallPermission =>
        state.message ?? '请完成安装权限授权。',
      AppUpdateStatus.installLaunching => state.message ?? '正在打开安装器…',
      AppUpdateStatus.completed => state.message ?? '更新流程已触发。',
      AppUpdateStatus.error => state.message ?? '更新流程失败，请重试。',
    };
  }
}
