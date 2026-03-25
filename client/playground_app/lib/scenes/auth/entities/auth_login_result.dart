class AuthLoginResult {
  const AuthLoginResult({
    required this.token,
    required this.userId,
    required this.mustSetPassword,
  });

  factory AuthLoginResult.fromJson(Map<String, dynamic> json) {
    return AuthLoginResult(
      token: json['token'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      mustSetPassword: json['must_set_password'] as bool? ?? false,
    );
  }

  final String token;
  final String userId;
  final bool mustSetPassword;
}
