import 'package:flutter/material.dart';

import '../controller/im_playground_view_state.dart';

class ImLoginView extends StatelessWidget {
  const ImLoginView({
    super.key,
    required this.state,
    required this.phoneController,
    required this.codeController,
    required this.onSendCode,
    required this.onLogin,
  });

  final ImPlaygroundViewState state;
  final TextEditingController phoneController;
  final TextEditingController codeController;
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
                  const Text(
                    '登录后进入公共聊天室，体验 JWT 鉴权与心跳保活。',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Color(0xFF666666)),
                  ),
                  const SizedBox(height: 32),
                  _WechatInputField(
                    key: const Key('im-login-phone-field'),
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    hintText: '请输入手机号',
                  ),
                  const SizedBox(height: 12),
                  Row(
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
                        onPressed:
                            state.isSendingCode || state.countdownSeconds > 0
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
                  ),
                  if (state.debugSmsCode != null) ...[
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
                        : const Text('验证并登录'),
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

class _WechatInputField extends StatelessWidget {
  const _WechatInputField({
    super.key,
    required this.controller,
    required this.keyboardType,
    required this.hintText,
  });

  final TextEditingController controller;
  final TextInputType keyboardType;
  final String hintText;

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
