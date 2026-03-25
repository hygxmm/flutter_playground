import '../entities/update_device_context.dart';
import '../entities/update_info.dart';
import '../network/app_update_api.dart';

abstract class AppUpdateRepositoryClient {
  Future<UpdateInfo> fetchUpdateInfo(UpdateDeviceContext context);
}

class AppUpdateRepository implements AppUpdateRepositoryClient {
  AppUpdateRepository({required AppUpdateApiClient api}) : _api = api;

  final AppUpdateApiClient _api;

  @override
  Future<UpdateInfo> fetchUpdateInfo(UpdateDeviceContext context) {
    return _api.fetchUpdateInfo(context);
  }
}
