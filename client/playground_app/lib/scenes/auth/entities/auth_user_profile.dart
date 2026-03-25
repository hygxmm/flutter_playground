class AuthUserProfile {
  const AuthUserProfile({
    required this.userId,
    required this.nickname,
    required this.avatar,
    required this.phone,
  });

  factory AuthUserProfile.fromJson(Map<String, dynamic> json) {
    return AuthUserProfile(
      userId: json['user_id'] as String? ?? '',
      nickname: json['nickname'] as String? ?? '',
      avatar: json['avatar'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
    );
  }

  final String userId;
  final String nickname;
  final String avatar;
  final String phone;
}
