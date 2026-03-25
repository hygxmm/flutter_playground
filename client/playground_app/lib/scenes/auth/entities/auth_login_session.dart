import 'auth_user_profile.dart';

class AuthLoginSession {
  const AuthLoginSession({
    required this.profile,
    required this.mustSetPassword,
  });

  final AuthUserProfile profile;
  final bool mustSetPassword;
}
