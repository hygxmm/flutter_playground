import '../entities/update_device_context.dart';
import '../entities/update_info.dart';

enum AppUpdateStatus {
  loading,
  idle,
  checking,
  upToDate,
  optionalUpdate,
  requiredUpdate,
  storeLaunching,
  downloading,
  awaitingInstallPermission,
  installLaunching,
  completed,
  error,
}

class AppUpdateViewState {
  const AppUpdateViewState({
    required this.status,
    this.device,
    this.updateInfo,
    this.message,
  });

  const AppUpdateViewState.loading() : this(status: AppUpdateStatus.loading);

  const AppUpdateViewState.idle(UpdateDeviceContext device)
    : this(status: AppUpdateStatus.idle, device: device);

  const AppUpdateViewState.checking({
    required UpdateDeviceContext device,
    UpdateInfo? updateInfo,
  }) : this(
         status: AppUpdateStatus.checking,
         device: device,
         updateInfo: updateInfo,
       );

  const AppUpdateViewState.upToDate({
    required UpdateDeviceContext device,
    required UpdateInfo updateInfo,
  }) : this(
         status: AppUpdateStatus.upToDate,
         device: device,
         updateInfo: updateInfo,
       );

  const AppUpdateViewState.optional({
    required UpdateDeviceContext device,
    required UpdateInfo updateInfo,
  }) : this(
         status: AppUpdateStatus.optionalUpdate,
         device: device,
         updateInfo: updateInfo,
       );

  const AppUpdateViewState.required({
    required UpdateDeviceContext device,
    required UpdateInfo updateInfo,
  }) : this(
         status: AppUpdateStatus.requiredUpdate,
         device: device,
         updateInfo: updateInfo,
       );

  const AppUpdateViewState.progress({
    required AppUpdateStatus status,
    required UpdateDeviceContext device,
    required UpdateInfo updateInfo,
    String? message,
  }) : this(
         status: status,
         device: device,
         updateInfo: updateInfo,
         message: message,
       );

  const AppUpdateViewState.error({
    required UpdateDeviceContext? device,
    UpdateInfo? updateInfo,
    required String message,
  }) : this(
         status: AppUpdateStatus.error,
         device: device,
         updateInfo: updateInfo,
         message: message,
       );

  final AppUpdateStatus status;
  final UpdateDeviceContext? device;
  final UpdateInfo? updateInfo;
  final String? message;
}
