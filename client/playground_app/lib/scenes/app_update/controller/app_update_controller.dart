import 'package:flutter/foundation.dart';

import '../entities/update_device_context.dart';
import '../entities/update_info.dart';
import '../repositories/app_update_repository.dart';
import '../services/platform_update_bridge.dart';
import '../services/update_resolution_service.dart';
import 'app_update_view_state.dart';

class AppUpdateController extends ChangeNotifier {
  AppUpdateController({
    required AppUpdateRepositoryClient repository,
    required PlatformUpdateBridge bridge,
    required UpdateResolutionService resolutionService,
  }) : _repository = repository,
       _bridge = bridge,
       _resolutionService = resolutionService;

  final AppUpdateRepositoryClient _repository;
  final PlatformUpdateBridge _bridge;
  final UpdateResolutionService _resolutionService;

  AppUpdateViewState _state = const AppUpdateViewState.loading();
  DownloadedApk? _downloadedApk;

  AppUpdateViewState get state => _state;

  Future<void> initialize() async {
    try {
      final device = await _bridge.getDeviceContext();
      _state = AppUpdateViewState.idle(device);
    } catch (_) {
      _state = const AppUpdateViewState.error(
        device: null,
        message: '设备信息读取失败，请稍后重试。',
      );
    }

    notifyListeners();
  }

  Future<void> checkForUpdate() async {
    final device = _state.device;
    if (device == null) {
      return;
    }

    _state = AppUpdateViewState.checking(
      device: device,
      updateInfo: _state.updateInfo,
    );
    notifyListeners();

    try {
      final updateInfo = await _repository.fetchUpdateInfo(device);
      final availability = _resolutionService.resolveAvailability(
        currentVersion: device.currentVersion,
        update: updateInfo,
      );

      switch (availability) {
        case UpdateAvailability.upToDate:
          _state = AppUpdateViewState.upToDate(
            device: device,
            updateInfo: updateInfo,
          );
        case UpdateAvailability.optional:
          _state = AppUpdateViewState.optional(
            device: device,
            updateInfo: updateInfo,
          );
        case UpdateAvailability.required:
          _state = AppUpdateViewState.required(
            device: device,
            updateInfo: updateInfo,
          );
      }
    } catch (_) {
      _state = AppUpdateViewState.error(
        device: device,
        updateInfo: _state.updateInfo,
        message: '更新检查失败，请稍后重试。',
      );
    }

    notifyListeners();
  }

  void dismissUpdateDialog() {
    final device = _state.device;
    final updateInfo = _state.updateInfo;
    if (device == null || updateInfo == null) {
      return;
    }

    _state = AppUpdateViewState.idle(device);
    notifyListeners();
  }

  Future<void> applyUpdate() async {
    final device = _state.device;
    final updateInfo = _state.updateInfo;
    if (device == null || updateInfo == null) {
      return;
    }

    final launchPlan = _resolutionService.resolveAction(
      device: device,
      update: updateInfo,
    );

    switch (launchPlan.mode) {
      case UpdateLaunchMode.store:
        _state = AppUpdateViewState.progress(
          status: AppUpdateStatus.storeLaunching,
          device: device,
          updateInfo: updateInfo,
          message: '正在拉起应用商店…',
        );
        notifyListeners();

        final launched = await _bridge.launchStore(launchPlan.store!.url);
        if (launched) {
          _state = AppUpdateViewState.progress(
            status: AppUpdateStatus.completed,
            device: device,
            updateInfo: updateInfo,
            message: '应用商店已打开，请继续完成更新。',
          );
          notifyListeners();
          return;
        }

        if (device.platform == UpdatePlatform.ios) {
          await _bridge.launchExternalUrl(launchPlan.fallbackUrl ?? '');
          _state = AppUpdateViewState.progress(
            status: AppUpdateStatus.completed,
            device: device,
            updateInfo: updateInfo,
            message: 'App Store 不可用，已跳转到下载页。',
          );
          notifyListeners();
          return;
        }

        await _fallbackToApk(device, updateInfo, launchPlan.fallbackUrl ?? '');
      case UpdateLaunchMode.apk:
        await _downloadAndInstall(
          device: device,
          updateInfo: updateInfo,
          apkUrl: launchPlan.apkUrl ?? '',
        );
      case UpdateLaunchMode.browser:
        await _bridge.launchExternalUrl(launchPlan.fallbackUrl ?? '');
        _state = AppUpdateViewState.progress(
          status: AppUpdateStatus.completed,
          device: device,
          updateInfo: updateInfo,
          message: '已跳转到下载页，请继续完成更新。',
        );
        notifyListeners();
    }
  }

  Future<void> continueInstall() async {
    final device = _state.device;
    final updateInfo = _state.updateInfo;
    if (device == null || updateInfo == null) {
      return;
    }

    final opened = await _bridge.openInstallSettings();
    if (!opened) {
      _state = AppUpdateViewState.error(
        device: device,
        updateInfo: updateInfo,
        message: '无法打开安装权限设置页，请手动授权后重试。',
      );
      notifyListeners();
      return;
    }

    _state = AppUpdateViewState.progress(
      status: AppUpdateStatus.awaitingInstallPermission,
      device: device,
      updateInfo: updateInfo,
      message: '请完成安装权限授权后返回应用。',
    );
    notifyListeners();
  }

  Future<void> resumeInstallAfterPermission() async {
    final device = _state.device;
    final updateInfo = _state.updateInfo;
    final downloadedApk = _downloadedApk;
    if (device == null ||
        updateInfo == null ||
        downloadedApk == null ||
        _state.status != AppUpdateStatus.awaitingInstallPermission) {
      return;
    }

    final canInstall = await _bridge.canInstallApk();
    if (!canInstall) {
      return;
    }

    _state = AppUpdateViewState.progress(
      status: AppUpdateStatus.installLaunching,
      device: device,
      updateInfo: updateInfo,
      message: '权限已授权，正在拉起安装器…',
    );
    notifyListeners();

    final installed = await _bridge.installApk(downloadedApk.path);
    _state = AppUpdateViewState.progress(
      status: installed ? AppUpdateStatus.completed : AppUpdateStatus.error,
      device: device,
      updateInfo: updateInfo,
      message: installed ? '安装器已打开，请继续完成更新。' : '安装器拉起失败，请重试。',
    );
    notifyListeners();
  }

  Future<void> _fallbackToApk(
    UpdateDeviceContext device,
    UpdateInfo updateInfo,
    String fallbackUrl,
  ) async {
    if (updateInfo.apkUrl.isNotEmpty) {
      await _downloadAndInstall(
        device: device,
        updateInfo: updateInfo,
        apkUrl: updateInfo.apkUrl,
      );
      return;
    }

    await _bridge.launchExternalUrl(fallbackUrl);
    _state = AppUpdateViewState.progress(
      status: AppUpdateStatus.completed,
      device: device,
      updateInfo: updateInfo,
      message: '应用商店不可用，已跳转到下载页。',
    );
    notifyListeners();
  }

  Future<void> _downloadAndInstall({
    required UpdateDeviceContext device,
    required UpdateInfo updateInfo,
    required String apkUrl,
  }) async {
    try {
      _state = AppUpdateViewState.progress(
        status: AppUpdateStatus.downloading,
        device: device,
        updateInfo: updateInfo,
        message: '正在下载 APK…',
      );
      notifyListeners();

      final apk = await _bridge.downloadApk(apkUrl);
      _downloadedApk = apk;
      final canInstall = await _bridge.canInstallApk();

      if (!canInstall) {
        _state = AppUpdateViewState.progress(
          status: AppUpdateStatus.awaitingInstallPermission,
          device: device,
          updateInfo: updateInfo,
          message: '需要开启未知来源安装权限。',
        );
        notifyListeners();
        return;
      }

      _state = AppUpdateViewState.progress(
        status: AppUpdateStatus.installLaunching,
        device: device,
        updateInfo: updateInfo,
        message: '正在拉起安装器…',
      );
      notifyListeners();

      final installed = await _bridge.installApk(apk.path);
      _state = AppUpdateViewState.progress(
        status: installed ? AppUpdateStatus.completed : AppUpdateStatus.error,
        device: device,
        updateInfo: updateInfo,
        message: installed ? '安装器已打开，请继续完成更新。' : '安装器拉起失败，请重试。',
      );
    } catch (_) {
      _state = AppUpdateViewState.error(
        device: device,
        updateInfo: updateInfo,
        message: 'APK 下载失败，请稍后重试。',
      );
    }

    notifyListeners();
  }
}
