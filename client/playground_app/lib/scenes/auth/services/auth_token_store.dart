import 'package:shared_preferences/shared_preferences.dart';

abstract class AuthTokenStore {
  Future<String?> readToken();

  Future<void> saveToken(String token);

  Future<void> clearToken();
}

class SharedPrefsAuthTokenStore implements AuthTokenStore {
  SharedPrefsAuthTokenStore({Future<SharedPreferences>? preferences})
    : _preferences = preferences ?? SharedPreferences.getInstance();

  static const _tokenKey = 'playground.auth.token';

  final Future<SharedPreferences> _preferences;

  @override
  Future<void> clearToken() async {
    final preferences = await _preferences;
    await preferences.remove(_tokenKey);
  }

  @override
  Future<String?> readToken() async {
    final preferences = await _preferences;
    return preferences.getString(_tokenKey);
  }

  @override
  Future<void> saveToken(String token) async {
    final preferences = await _preferences;
    await preferences.setString(_tokenKey, token);
  }
}
