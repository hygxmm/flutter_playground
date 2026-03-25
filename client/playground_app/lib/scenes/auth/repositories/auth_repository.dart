import '../entities/auth_login_session.dart';
import '../entities/auth_login_result.dart';
import '../entities/auth_user_profile.dart';
import '../network/auth_api.dart';
import '../services/auth_token_store.dart';

abstract class AuthRepositoryClient {
  Future<bool> hasSession();

  Future<String> sendSmsCode(String phone);

  Future<AuthLoginSession> loginWithSms(String phone, String code);

  Future<AuthLoginSession> loginWithPassword(String phone, String password);

  Future<AuthUserProfile> fetchProfile();

  Future<void> setPassword(String password);

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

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
  Future<AuthLoginSession> loginWithSms(String phone, String code) async {
    final result = await _api.loginWithSms(phone: phone, code: code);
    return _saveTokenAndFetchProfile(result);
  }

  @override
  Future<AuthLoginSession> loginWithPassword(
    String phone,
    String password,
  ) async {
    final result = await _api.loginWithPassword(
      phone: phone,
      password: password,
    );
    return _saveTokenAndFetchProfile(result);
  }

  Future<AuthLoginSession> _saveTokenAndFetchProfile(
    AuthLoginResult result,
  ) async {
    await _tokenStore.saveToken(result.token);

    try {
      final profile = await _api.fetchProfile();
      return AuthLoginSession(
        profile: profile,
        mustSetPassword: result.mustSetPassword,
      );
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

  @override
  Future<void> setPassword(String password) {
    return _api.setPassword(password);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _api.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }
}
