import 'package:flutter/material.dart';

import '../entities/auth_user_profile.dart';

class AuthSetPasswordView extends StatelessWidget {
  const AuthSetPasswordView({
    super.key,
    required this.profile,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.isSubmitting,
    required this.errorMessage,
    required this.onSubmit,
  });

  final AuthUserProfile profile;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final bool isSubmitting;
  final String? errorMessage;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final nickname = profile.nickname.isEmpty
        ? profile.phone
        : profile.nickname;

    return SingleChildScrollView(
      key: const ValueKey('auth-set-password-view'),
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x160E1620),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0x1FFFFFFF)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '设置登录密码',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '完成后才进入正式登录态。',
                    style: TextStyle(
                      color: Color(0xC7D7DCE5),
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _InfoRow(label: '当前账号', value: nickname),
                  const SizedBox(height: 10),
                  _InfoRow(label: '手机号', value: profile.phone),
                  const SizedBox(height: 24),
                  _PasswordField(
                    fieldKey: const Key('auth-set-password-field'),
                    controller: passwordController,
                    hintText: '请输入 8 到 32 位密码',
                  ),
                  const SizedBox(height: 14),
                  _PasswordField(
                    fieldKey: const Key('auth-set-password-confirm-field'),
                    controller: confirmPasswordController,
                    hintText: '请再次输入密码',
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '密码需同时包含字母和数字。',
                    style: TextStyle(color: Color(0x7FD7DCE5), fontSize: 12),
                  ),
                  if (errorMessage case final message?) ...[
                    const SizedBox(height: 12),
                    Text(
                      message,
                      style: const TextStyle(
                        color: Color(0xFFFFB3AB),
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      onPressed: isSubmitting ? null : onSubmit,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF071017),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: Text(isSubmitting ? '保存中...' : '保存密码并继续'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0x78FFFFFF),
              fontSize: 12,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.fieldKey,
    required this.controller,
    required this.hintText,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String hintText;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: fieldKey,
      controller: controller,
      obscureText: true,
      style: const TextStyle(color: Colors.white, fontSize: 16),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: Color(0x66FFFFFF)),
        filled: true,
        fillColor: const Color(0x180E1620),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0x33CBE8FF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFF9FDEFF)),
        ),
      ),
    );
  }
}
