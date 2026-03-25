class AuthUserProfile {
  const AuthUserProfile({
    required this.userId,
    required this.nickname,
    required this.avatar,
    required this.phone,
    required this.hasPassword,
  });

  factory AuthUserProfile.fromJson(Map<String, dynamic> json) {
    return AuthUserProfile(
      userId: json['user_id'] as String? ?? '',
      nickname: json['nickname'] as String? ?? '',
      avatar: json['avatar'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      hasPassword: json['has_password'] as bool? ?? false,
    );
  }

  final String userId;
  final String nickname;
  final String avatar;
  final String phone;
  final bool hasPassword;

  AuthUserProfile copyWith({
    String? userId,
    String? nickname,
    String? avatar,
    String? phone,
    bool? hasPassword,
  }) {
    return AuthUserProfile(
      userId: userId ?? this.userId,
      nickname: nickname ?? this.nickname,
      avatar: avatar ?? this.avatar,
      phone: phone ?? this.phone,
      hasPassword: hasPassword ?? this.hasPassword,
    );
  }
}
