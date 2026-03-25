import 'package:dio/dio.dart';

import '../../conversation/network/playground_api_config.dart';
import '../entities/update_device_context.dart';
import '../entities/update_info.dart';

abstract class AppUpdateApiClient {
  Future<UpdateInfo> fetchUpdateInfo(UpdateDeviceContext context);
}

class AppUpdateApi implements AppUpdateApiClient {
  AppUpdateApi({
    Dio? dio,
    PlaygroundApiConfig config = const PlaygroundApiConfig(),
  }) : _dio = dio ?? Dio(BaseOptions(baseUrl: config.baseUrl));

  final Dio _dio;

  @override
  Future<UpdateInfo> fetchUpdateInfo(UpdateDeviceContext context) async {
    final response = await _dio.get<dynamic>(
      '/app/update',
      queryParameters: context.toQueryParameters(),
    );
    final data = response.data;

    if (data is! Map<String, dynamic>) {
      throw const FormatException('更新接口响应根节点必须是 Map。');
    }

    return UpdateInfo.fromJson(data);
  }
}
