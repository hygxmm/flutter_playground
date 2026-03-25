import 'package:flutter/material.dart';

import '../entities/auth_user_profile.dart';

class AuthProfileView extends StatelessWidget {
  const AuthProfileView({
    super.key,
    required this.profile,
    required this.onLogout,
  });

  final AuthUserProfile profile;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final nickname = profile.nickname.isEmpty ? '未命名用户' : profile.nickname;
    final avatarLabel = nickname.substring(0, 1);

    return SingleChildScrollView(
      key: const ValueKey('auth-profile-view'),
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 680),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '当前登录用户',
              style: TextStyle(
                color: Color(0x8AFFFFFF),
                fontSize: 12,
                letterSpacing: 2.4,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 28),
            CircleAvatar(
              radius: 34,
              backgroundColor: const Color(0x26B8E6FF),
              child: Text(
                avatarLabel,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              nickname,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 38,
                fontWeight: FontWeight.w700,
                height: 1.08,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Token 已保存，后续请求会自动附带 Authorization 头。',
              style: TextStyle(
                color: Color(0xC5D7DCE5),
                fontSize: 14,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 36),
            _ProfileRow(label: '用户 ID', value: profile.userId),
            const SizedBox(height: 16),
            _ProfileRow(label: '手机号', value: profile.phone),
            const SizedBox(height: 16),
            _ProfileRow(label: '头像地址', value: profile.avatar),
            const SizedBox(height: 36),
            SizedBox(
              width: 180,
              height: 54,
              child: OutlinedButton(
                onPressed: onLogout,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0x3DFFFFFF)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: const Text('退出登录'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0x78FFFFFF),
            fontSize: 12,
            letterSpacing: 1.6,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            height: 1.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        const Divider(color: Color(0x14FFFFFF), height: 1),
      ],
    );
  }
}
