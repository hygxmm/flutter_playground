import 'package:flutter/material.dart';

import '../controller/app_update_controller.dart';
import '../controller/app_update_view_state.dart';
import '../repositories/app_update_repository.dart';
import '../services/platform_update_bridge.dart';
import '../services/update_resolution_service.dart';
import '../widgets/app_update_dialog.dart';
import '../widgets/app_update_status_card.dart';
import '../widgets/download_progress_panel.dart';

class AppUpdatePage extends StatefulWidget {
  const AppUpdatePage({
    super.key,
    required this.repository,
    required this.bridge,
    required this.resolutionService,
  });

  final AppUpdateRepositoryClient repository;
  final PlatformUpdateBridge bridge;
  final UpdateResolutionService resolutionService;

  @override
  State<AppUpdatePage> createState() => _AppUpdatePageState();
}

class _AppUpdatePageState extends State<AppUpdatePage>
    with WidgetsBindingObserver {
  late final AppUpdateController _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AppUpdateController(
      repository: widget.repository,
      bridge: widget.bridge,
      resolutionService: widget.resolutionService,
    );
    _controller.initialize();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller.resumeInstallAfterPermission();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF091220), Color(0xFF03060B)],
          ),
        ),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) {
              final state = _controller.state;
              final updateInfo = state.updateInfo;
              final showDialog =
                  state.status == AppUpdateStatus.optionalUpdate ||
                  state.status == AppUpdateStatus.requiredUpdate;

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '应用更新系统',
                          style: TextStyle(
                            color: Color(0xFFF8F0E4),
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          '演练版本检查、品牌商店跳转、APK 下载与安装。',
                          style: TextStyle(
                            color: Color(0xCCE8DDCA),
                            fontSize: 15,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 24),
                        AppUpdateStatusCard(
                          state: state,
                          onCheckUpdate: _controller.checkForUpdate,
                        ),
                        const SizedBox(height: 20),
                        DownloadProgressPanel(state: state),
                        if (state.status ==
                            AppUpdateStatus.awaitingInstallPermission)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: FilledButton(
                              onPressed: _controller.continueInstall,
                              child: const Text('前往安装权限设置'),
                            ),
                          ),
                        if (showDialog && updateInfo != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 20),
                            child: AppUpdateDialog(
                              info: updateInfo,
                              forceUpdate:
                                  state.status ==
                                  AppUpdateStatus.requiredUpdate,
                              onConfirm: _controller.applyUpdate,
                              onDismiss: _controller.dismissUpdateDialog,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
