import '../entities/auth_user_profile.dart';
import '../network/auth_api.dart';
import '../services/auth_token_store.dart';

abstract class AuthRepositoryClient {
  Future<bool> hasSession();

  Future<String> sendSmsCode(String phone);

  Future<AuthUserProfile> login(String phone, String code);

  Future<AuthUserProfile> fetchProfile();

  Future<void> logout();
}

class AuthRepository implements AuthRepositoryClient {
  AuthRepository({
    required AuthApiClient api,
    required AuthTokenStore tokenStore,
  }) : _api = api,
       _tokenStore = tokenStore;

  final AuthApiClient _api;
  final AuthTokenStore _tokenStore;

  @override
  Future<AuthUserProfile> fetchProfile() {
    return _api.fetchProfile();
  }

  @override
  Future<bool> hasSession() async {
    final token = await _tokenStore.readToken();
    return token != null && token.trim().isNotEmpty;
  }

  @override
  Future<AuthUserProfile> login(String phone, String code) async {
    final result = await _api.login(phone: phone, code: code);
    await _tokenStore.saveToken(result.token);

    try {
      return await _api.fetchProfile();
    } catch (_) {
      await _tokenStore.clearToken();
      rethrow;
    }
  }

  @override
  Future<void> logout() {
    return _tokenStore.clearToken();
  }

  @override
  Future<String> sendSmsCode(String phone) {
    return _api.requestSmsCode(phone);
  }
}
