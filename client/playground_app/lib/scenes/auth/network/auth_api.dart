import 'package:dio/dio.dart';

import '../../conversation/network/playground_api_config.dart';
import '../entities/auth_login_result.dart';
import '../entities/auth_user_profile.dart';
import '../services/auth_token_store.dart';

abstract class AuthApiClient {
  Future<String> requestSmsCode(String phone);

  Future<AuthLoginResult> loginWithSms({
    required String phone,
    required String code,
  });

  Future<AuthLoginResult> loginWithPassword({
    required String phone,
    required String password,
  });

  Future<AuthUserProfile> fetchProfile();

  Future<void> setPassword(String password);

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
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
  Future<AuthLoginResult> loginWithSms({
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
  Future<AuthLoginResult> loginWithPassword({
    required String phone,
    required String password,
  }) async {
    final response = await _dio.post<dynamic>(
      '/auth/password/login',
      data: <String, dynamic>{'phone': phone, 'password': password},
    );

    return AuthLoginResult.fromJson(_requireJsonMap(response.data, '密码登录'));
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

  @override
  Future<void> setPassword(String password) async {
    await _dio.post<dynamic>(
      '/auth/password/set',
      data: <String, dynamic>{'password': password},
    );
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _dio.post<dynamic>(
      '/auth/password/change',
      data: <String, dynamic>{
        'current_password': currentPassword,
        'new_password': newPassword,
      },
    );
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
