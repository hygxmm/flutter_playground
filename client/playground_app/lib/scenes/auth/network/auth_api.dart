import 'package:dio/dio.dart';

import '../../conversation/network/playground_api_config.dart';
import '../entities/auth_login_result.dart';
import '../entities/auth_user_profile.dart';
import '../services/auth_token_store.dart';

abstract class AuthApiClient {
  Future<String> requestSmsCode(String phone);

  Future<AuthLoginResult> login({required String phone, required String code});

  Future<AuthUserProfile> fetchProfile();
}

class AuthApi implements AuthApiClient {
  AuthApi({
    Dio? dio,
    PlaygroundApiConfig config = const PlaygroundApiConfig(),
    required AuthTokenStore tokenStore,
  }) : _tokenStore = tokenStore,
       _dio = dio ?? Dio(BaseOptions(baseUrl: config.baseUrl)) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStore.readToken();
          if (token != null && token.trim().isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  final Dio _dio;
  final AuthTokenStore _tokenStore;

  @override
  Future<AuthUserProfile> fetchProfile() async {
    final response = await _dio.get<dynamic>('/user/profile');
    return AuthUserProfile.fromJson(_requireJsonMap(response.data, '资料'));
  }

  @override
  Future<AuthLoginResult> login({
    required String phone,
    required String code,
  }) async {
    final response = await _dio.post<dynamic>(
      '/auth/login',
      data: <String, dynamic>{'phone': phone, 'code': code},
    );

    return AuthLoginResult.fromJson(_requireJsonMap(response.data, '登录'));
  }

  @override
  Future<String> requestSmsCode(String phone) async {
    final response = await _dio.post<dynamic>(
      '/auth/sms',
      data: <String, dynamic>{'phone': phone},
    );
    final json = _requireJsonMap(response.data, '短信');
    final code = json['code'];

    if (code is! String || code.isEmpty) {
      throw const FormatException('短信接口返回的 code 必须是非空字符串。');
    }

    return code;
  }

  Map<String, dynamic> _requireJsonMap(dynamic data, String label) {
    if (data is Map<String, dynamic>) {
      return data;
    }

    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }

    throw FormatException('$label接口响应根节点必须是 Map。');
  }
}
