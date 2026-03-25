import 'package:flutter/material.dart';

import '../controller/auth_view_state.dart';

class AuthLoginView extends StatelessWidget {
  const AuthLoginView({
    super.key,
    required this.state,
    required this.phoneController,
    required this.codeController,
    required this.onSendCode,
    required this.onLogin,
  });

  final AuthViewState state;
  final TextEditingController phoneController;
  final TextEditingController codeController;
  final VoidCallback onSendCode;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          key: const ValueKey('auth-login-view'),
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 56),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _AuthTopBar(),
                const SizedBox(height: 88),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '用户认证',
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontSize: 44,
                          fontWeight: FontWeight.w700,
                          height: 1.04,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        '手机号与验证码完成登录，进入受 JWT 保护的用户资料链路。',
                        style: TextStyle(
                          color: Color(0xC7D7DCE5),
                          fontSize: 15,
                          height: 1.7,
                        ),
                      ),
                      const SizedBox(height: 28),
                      _AuthInputField(
                        key: const Key('auth-phone-field'),
                        controller: phoneController,
                        hintText: '输入 11 位手机号',
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _AuthInputField(
                              key: const Key('auth-code-field'),
                              controller: codeController,
                              hintText: '输入 6 位验证码',
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 132,
                            height: 58,
                            child: FilledButton(
                              onPressed:
                                  state.isSendingCode ||
                                      state.countdownSeconds > 0
                                  ? null
                                  : onSendCode,
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFB8E6FF),
                                foregroundColor: const Color(0xFF02131D),
                                disabledBackgroundColor: const Color(
                                  0x332C6D8E,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: Text(
                                state.countdownSeconds > 0
                                    ? '${state.countdownSeconds} s'
                                    : '发送验证码',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 58,
                        child: FilledButton(
                          onPressed: state.isSubmitting ? null : onLogin,
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF071017),
                            disabledBackgroundColor: const Color(0x33FFFFFF),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: Text(state.isSubmitting ? '登录中...' : '验证并登录'),
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (state.debugSmsCode case final debugCode?)
                        Text(
                          '调试验证码 $debugCode',
                          style: const TextStyle(
                            color: Color(0xFFAEDFFF),
                            fontSize: 13,
                            letterSpacing: 0.4,
                          ),
                        ),
                      if (state.errorMessage case final errorMessage?)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            errorMessage,
                            style: const TextStyle(
                              color: Color(0xFFFFB3AB),
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                        ),
                      const SizedBox(height: 42),
                      const Wrap(
                        spacing: 18,
                        runSpacing: 10,
                        children: [
                          _AuthFeatureTag(label: '短信验证码'),
                          _AuthFeatureTag(label: '60 秒倒计时'),
                          _AuthFeatureTag(label: 'Bearer Token'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AuthTopBar extends StatelessWidget {
  const _AuthTopBar();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Text(
          'Flash IM Playground',
          style: TextStyle(
            color: Color(0x99FFFFFF),
            fontSize: 12,
            letterSpacing: 2.6,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _AuthFeatureTag extends StatelessWidget {
  const _AuthFeatureTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        color: Color(0x87E8F1FF),
        fontSize: 12,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _AuthInputField extends StatelessWidget {
  const _AuthInputField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.keyboardType,
  });

  final TextEditingController controller;
  final String hintText;
  final TextInputType keyboardType;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: key,
      controller: controller,
      keyboardType: keyboardType,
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
