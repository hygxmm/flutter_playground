import 'package:flutter/material.dart';

import '../controller/im_playground_view_state.dart';

class ImLoginView extends StatelessWidget {
  const ImLoginView({
    super.key,
    required this.state,
    required this.phoneController,
    required this.codeController,
    required this.passwordController,
    required this.onLoginModeChanged,
    required this.onSendCode,
    required this.onLogin,
  });

  final ImPlaygroundViewState state;
  final TextEditingController phoneController;
  final TextEditingController codeController;
  final TextEditingController passwordController;
  final ValueChanged<ImLoginMode> onLoginModeChanged;
  final VoidCallback onSendCode;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 32),
                  const Icon(
                    Icons.wechat_rounded,
                    size: 60,
                    color: Color(0xFF07C160),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '手机号登录',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF111111),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    state.loginMode == ImLoginMode.smsCode
                        ? '登录后进入公共聊天室，体验 JWT 鉴权与心跳保活。'
                        : '支持手机号加密码直接进入 IM，适配首次设密后的常规登录。',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF666666),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _ModeSwitch(
                    mode: state.loginMode,
                    onChanged: onLoginModeChanged,
                  ),
                  const SizedBox(height: 24),
                  _WechatInputField(
                    key: const Key('im-login-phone-field'),
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    hintText: '请输入手机号',
                  ),
                  const SizedBox(height: 12),
                  if (state.loginMode == ImLoginMode.smsCode)
                    _SmsCodeInputRow(
                      state: state,
                      codeController: codeController,
                      onSendCode: onSendCode,
                    )
                  else
                    _WechatInputField(
                      key: const Key('im-login-password-field'),
                      controller: passwordController,
                      keyboardType: TextInputType.visiblePassword,
                      hintText: '请输入登录密码',
                      obscureText: true,
                    ),
                  if (state.loginMode == ImLoginMode.smsCode &&
                      state.debugSmsCode != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      '调试验证码：${state.debugSmsCode}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF07C160),
                      ),
                    ),
                  ],
                  if (state.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      state.errorMessage!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFFD93025),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: state.isSubmitting ? null : onLogin,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF07C160),
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: state.isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            state.loginMode == ImLoginMode.smsCode
                                ? '验证并登录'
                                : '密码登录并进入 IM',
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

class _SmsCodeInputRow extends StatelessWidget {
  const _SmsCodeInputRow({
    required this.state,
    required this.codeController,
    required this.onSendCode,
  });

  final ImPlaygroundViewState state;
  final TextEditingController codeController;
  final VoidCallback onSendCode;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _WechatInputField(
            key: const Key('im-login-code-field'),
            controller: codeController,
            keyboardType: TextInputType.number,
            hintText: '请输入验证码',
          ),
        ),
        const SizedBox(width: 10),
        OutlinedButton(
          onPressed: state.isSendingCode || state.countdownSeconds > 0
              ? null
              : onSendCode,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(112, 54),
            foregroundColor: const Color(0xFF07C160),
            side: const BorderSide(color: Color(0xFF07C160)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(
            state.countdownSeconds > 0
                ? '${state.countdownSeconds} s'
                : '发送验证码',
          ),
        ),
      ],
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});

  final ImLoginMode mode;
  final ValueChanged<ImLoginMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _ModeButton(
          label: '验证码登录',
          selected: mode == ImLoginMode.smsCode,
          onTap: () => onChanged(ImLoginMode.smsCode),
        ),
        const SizedBox(width: 10),
        _ModeButton(
          label: '密码登录',
          selected: mode == ImLoginMode.password,
          onTap: () => onChanged(ImLoginMode.password),
        ),
      ],
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: FilledButton.tonal(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: selected
              ? const Color(0xFF07C160)
              : const Color(0xFFE6F7ED),
          foregroundColor: selected ? Colors.white : const Color(0xFF0D5A2D),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          minimumSize: const Size.fromHeight(48),
        ),
        child: Text(label),
      ),
    );
  }
}

class _WechatInputField extends StatelessWidget {
  const _WechatInputField({
    super.key,
    required this.controller,
    required this.keyboardType,
    required this.hintText,
    this.obscureText = false,
  });

  final TextEditingController controller;
  final TextInputType keyboardType;
  final String hintText;
  final bool obscureText;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD9D9D9)),
      ),
      child: TextField(
        key: key,
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(color: Color(0xFF9A9A9A)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
      ),
    );
  }
}
