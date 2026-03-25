import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import 'package:flash_im_playground/scenes/auth/network/auth_api.dart';
import 'package:flash_im_playground/scenes/auth/services/auth_token_store.dart';

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late _MemoryAuthTokenStore tokenStore;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:3001'));
    adapter = DioAdapter(dio: dio);
    tokenStore = _MemoryAuthTokenStore();
  });

  test('AuthApi 能请求短信验证码', () async {
    adapter.onPost(
      '/auth/sms',
      (server) => server.reply(200, <String, dynamic>{'code': '654321'}),
      data: <String, dynamic>{'phone': '13800138000'},
    );

    final api = AuthApi(dio: dio, tokenStore: tokenStore);
    final code = await api.requestSmsCode('13800138000');

    expect(code, '654321');
  });

  test('AuthApi 能解析登录响应', () async {
    adapter.onPost(
      '/auth/login',
      (server) => server.reply(200, <String, dynamic>{
        'token': 'jwt-token',
        'user_id': 'user-7',
        'must_set_password': true,
      }),
      data: <String, dynamic>{'phone': '13800138000', 'code': '654321'},
    );

    final api = AuthApi(dio: dio, tokenStore: tokenStore);
    final result = await api.loginWithSms(phone: '13800138000', code: '654321');

    expect(result.token, 'jwt-token');
    expect(result.userId, 'user-7');
    expect(result.mustSetPassword, isTrue);
  });

  test('AuthApi 能请求密码登录', () async {
    adapter.onPost(
      '/auth/password/login',
      (server) => server.reply(200, <String, dynamic>{
        'token': 'jwt-token',
        'user_id': 'user-8',
        'must_set_password': false,
      }),
      data: <String, dynamic>{
        'phone': '13800138000',
        'password': 'Password123',
      },
    );

    final api = AuthApi(dio: dio, tokenStore: tokenStore);
    final result = await api.loginWithPassword(
      phone: '13800138000',
      password: 'Password123',
    );

    expect(result.userId, 'user-8');
    expect(result.mustSetPassword, isFalse);
  });

  test('AuthApi 在短信响应根节点不是 Map 时抛出格式异常', () async {
    adapter.onPost(
      '/auth/sms',
      (server) => server.reply(200, <dynamic>[]),
      data: <String, dynamic>{'phone': '13800138000'},
    );

    final api = AuthApi(dio: dio, tokenStore: tokenStore);

    await expectLater(
      api.requestSmsCode('13800138000'),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('Map'),
        ),
      ),
    );
  });

  test('AuthApi 在短信响应缺少非空 code 时抛出格式异常', () async {
    adapter.onPost(
      '/auth/sms',
      (server) => server.reply(200, <String, dynamic>{'code': ''}),
      data: <String, dynamic>{'phone': '13800138000'},
    );

    final api = AuthApi(dio: dio, tokenStore: tokenStore);

    await expectLater(
      api.requestSmsCode('13800138000'),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('code'),
        ),
      ),
    );
  });

  test('AuthApi 在登录响应根节点不是 Map 时抛出格式异常', () async {
    adapter.onPost(
      '/auth/login',
      (server) => server.reply(200, <dynamic>[]),
      data: <String, dynamic>{'phone': '13800138000', 'code': '654321'},
    );

    final api = AuthApi(dio: dio, tokenStore: tokenStore);

    await expectLater(
      api.loginWithSms(phone: '13800138000', code: '654321'),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('Map'),
        ),
      ),
    );
  });

  test('AuthApi 获取资料时会自动携带 Bearer Token', () async {
    tokenStore.token = 'jwt-token';
    RequestOptions? capturedRequest;

    adapter.onGet(
      '/user/profile',
      (server) => server.reply(200, <String, dynamic>{
        'user_id': 'user-7',
        'nickname': '夜航',
        'avatar': 'https://static.flashim.example.com/avatar/default.png',
        'phone': '13800138000',
        'has_password': true,
      }),
    );

    final api = AuthApi(dio: dio, tokenStore: tokenStore);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          capturedRequest = options;
          handler.next(options);
        },
      ),
    );

    final profile = await api.fetchProfile();

    expect(profile.userId, 'user-7');
    expect(profile.hasPassword, isTrue);
    expect(capturedRequest?.headers['Authorization'], 'Bearer jwt-token');
  });

  test('AuthApi 在本地 token 为空白时不会注入 Authorization 头', () async {
    tokenStore.token = '   ';
    RequestOptions? capturedRequest;

    adapter.onGet(
      '/user/profile',
      (server) => server.reply(200, <String, dynamic>{
        'user_id': 'user-7',
        'nickname': '夜航',
        'avatar': 'https://static.flashim.example.com/avatar/default.png',
        'phone': '13800138000',
        'has_password': false,
      }),
    );

    final api = AuthApi(dio: dio, tokenStore: tokenStore);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          capturedRequest = options;
          handler.next(options);
        },
      ),
    );

    await api.fetchProfile();

    expect(capturedRequest?.headers.containsKey('Authorization'), isFalse);
  });

  test('AuthApi 在资料响应根节点不是 Map 时抛出格式异常', () async {
    adapter.onGet('/user/profile', (server) => server.reply(200, <dynamic>[]));

    final api = AuthApi(dio: dio, tokenStore: tokenStore);

    await expectLater(
      api.fetchProfile(),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('Map'),
        ),
      ),
    );
  });

  test('AuthApi 设密时会自动携带 Bearer Token', () async {
    tokenStore.token = 'jwt-token';
    RequestOptions? capturedRequest;

    adapter.onPost(
      '/auth/password/set',
      (server) => server.reply(204, null),
      data: <String, dynamic>{'password': 'Password123'},
    );

    final api = AuthApi(dio: dio, tokenStore: tokenStore);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          capturedRequest = options;
          handler.next(options);
        },
      ),
    );

    await api.setPassword('Password123');

    expect(capturedRequest?.headers['Authorization'], 'Bearer jwt-token');
  });

  test('AuthApi 能发起改密请求', () async {
    adapter.onPost(
      '/auth/password/change',
      (server) => server.reply(204, null),
      data: <String, dynamic>{
        'current_password': 'Password123',
        'new_password': 'Password456',
      },
    );

    final api = AuthApi(dio: dio, tokenStore: tokenStore);

    await api.changePassword(
      currentPassword: 'Password123',
      newPassword: 'Password456',
    );
  });
}

class _MemoryAuthTokenStore implements AuthTokenStore {
  String? token;

  @override
  Future<void> clearToken() async {
    token = null;
  }

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String nextToken) async {
    token = nextToken;
  }
}
