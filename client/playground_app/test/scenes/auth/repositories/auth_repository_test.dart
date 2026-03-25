import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/auth/entities/auth_login_result.dart';
import 'package:flash_im_playground/scenes/auth/entities/auth_user_profile.dart';
import 'package:flash_im_playground/scenes/auth/network/auth_api.dart';
import 'package:flash_im_playground/scenes/auth/repositories/auth_repository.dart';
import 'package:flash_im_playground/scenes/auth/services/auth_token_store.dart';

void main() {
  test('AuthRepository 登录成功后保存 token 并返回资料', () async {
    final tokenStore = _MemoryAuthTokenStore();
    final api = _FakeAuthApi(
      loginResult: const AuthLoginResult(token: 'jwt-token', userId: 'user-9'),
      profile: const AuthUserProfile(
        userId: 'user-9',
        nickname: '13800138009',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138009',
      ),
    );
    final repository = AuthRepository(api: api, tokenStore: tokenStore);

    final profile = await repository.login('13800138009', '654321');

    expect(tokenStore.token, 'jwt-token');
    expect(profile.userId, 'user-9');
    expect(api.fetchProfileCallCount, 1);
  });

  test('AuthRepository 能根据本地 token 判断是否存在会话', () async {
    final tokenStore = _MemoryAuthTokenStore()..token = 'jwt-token';
    final repository = AuthRepository(
      api: _FakeAuthApi.empty(),
      tokenStore: tokenStore,
    );

    expect(await repository.hasSession(), isTrue);
  });

  test('AuthRepository 对空白 token 视为无会话', () async {
    final tokenStore = _MemoryAuthTokenStore()..token = '   ';
    final repository = AuthRepository(
      api: _FakeAuthApi.empty(),
      tokenStore: tokenStore,
    );

    expect(await repository.hasSession(), isFalse);
  });

  test('AuthRepository 登录后拉取资料失败时会清除 token 并继续抛错', () async {
    final tokenStore = _MemoryAuthTokenStore();
    final api = _FakeAuthApi(
      loginResult: const AuthLoginResult(token: 'jwt-token', userId: 'user-9'),
      fetchProfileError: StateError('profile failed'),
    );
    final repository = AuthRepository(api: api, tokenStore: tokenStore);

    await expectLater(
      repository.login('13800138009', '654321'),
      throwsA(isA<StateError>()),
    );

    expect(tokenStore.token, isNull);
    expect(api.fetchProfileCallCount, 1);
  });

  test('AuthRepository 会把发送验证码请求委托给接口层', () async {
    final api = _FakeAuthApi(
      smsCode: '123456',
      profile: const AuthUserProfile(
        userId: 'user-1',
        nickname: '13800138000',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138000',
      ),
    );
    final repository = AuthRepository(
      api: api,
      tokenStore: _MemoryAuthTokenStore(),
    );

    final code = await repository.sendSmsCode('13800138000');

    expect(code, '123456');
    expect(api.lastSmsPhone, '13800138000');
  });

  test('AuthRepository 会把获取资料请求委托给接口层', () async {
    final api = _FakeAuthApi(
      profile: const AuthUserProfile(
        userId: 'user-9',
        nickname: '13800138009',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138009',
      ),
    );
    final repository = AuthRepository(
      api: api,
      tokenStore: _MemoryAuthTokenStore(),
    );

    final profile = await repository.fetchProfile();

    expect(profile.userId, 'user-9');
    expect(api.fetchProfileCallCount, 1);
  });

  test('AuthRepository 退出登录时会清除 token', () async {
    final tokenStore = _MemoryAuthTokenStore()..token = 'jwt-token';
    final repository = AuthRepository(
      api: _FakeAuthApi.empty(),
      tokenStore: tokenStore,
    );

    await repository.logout();

    expect(tokenStore.token, isNull);
  });
}

class _FakeAuthApi implements AuthApiClient {
  _FakeAuthApi({
    this.loginResult,
    this.profile,
    this.fetchProfileError,
    this.smsCode = '654321',
  });

  _FakeAuthApi.empty()
    : loginResult = null,
      profile = null,
      fetchProfileError = null,
      smsCode = '654321';

  final AuthLoginResult? loginResult;
  final AuthUserProfile? profile;
  final Object? fetchProfileError;
  final String smsCode;
  int fetchProfileCallCount = 0;
  String? lastSmsPhone;

  @override
  Future<AuthUserProfile> fetchProfile() async {
    fetchProfileCallCount += 1;
    if (fetchProfileError case final error?) {
      throw error;
    }
    return profile!;
  }

  @override
  Future<AuthLoginResult> login({
    required String phone,
    required String code,
  }) async {
    return loginResult!;
  }

  @override
  Future<String> requestSmsCode(String phone) async {
    lastSmsPhone = phone;
    return smsCode;
  }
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
