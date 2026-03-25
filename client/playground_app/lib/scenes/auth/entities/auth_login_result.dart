class AuthLoginResult {
  const AuthLoginResult({required this.token, required this.userId});

  factory AuthLoginResult.fromJson(Map<String, dynamic> json) {
    return AuthLoginResult(
      token: json['token'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
    );
  }

  final String token;
  final String userId;
}
