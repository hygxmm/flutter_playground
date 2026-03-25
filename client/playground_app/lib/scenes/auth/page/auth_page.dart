import 'package:flutter/material.dart';

import '../controller/auth_controller.dart';
import '../controller/auth_view_state.dart';
import '../repositories/auth_repository.dart';
import '../widgets/auth_login_view.dart';
import '../widgets/auth_profile_view.dart';
import '../widgets/auth_set_password_view.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.repository});

  final AuthRepositoryClient repository;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  late final AuthController _controller;
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = AuthController(repository: widget.repository);
    _controller.initialize();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xFF04070B),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0A1018), Color(0xFF030507)],
          ),
        ),
        child: Stack(
          children: [
            const _AuthBackdrop(),
            SafeArea(
              child: ListenableBuilder(
                listenable: _controller,
                builder: (context, _) {
                  final state = _controller.state;
                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 420),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: _buildStage(state),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStage(AuthViewState state) {
    return switch (state.stage) {
      AuthStage.checkingSession => const Center(
        child: CircularProgressIndicator(color: Color(0xFFB8E6FF)),
      ),
      AuthStage.login => AuthLoginView(
        state: state,
        phoneController: _phoneController,
        codeController: _codeController,
        passwordController: _passwordController,
        onLoginModeChanged: _handleLoginModeChanged,
        onSendCode: () => _controller.sendSmsCode(_phoneController.text),
        onLogin: () => _submitLogin(state),
      ),
      AuthStage.setPassword => AuthSetPasswordView(
        profile: state.profile!,
        passwordController: _passwordController,
        confirmPasswordController: _confirmPasswordController,
        isSubmitting: state.isSubmitting,
        errorMessage: state.errorMessage,
        onSubmit: () => _controller.submitPasswordSetup(
          _passwordController.text,
          _confirmPasswordController.text,
        ),
      ),
      AuthStage.profile => AuthProfileView(
        profile: state.profile!,
        onLogout: () {
          _clearTransientFields();
          _controller.logout();
        },
      ),
    };
  }

  void _handleLoginModeChanged(AuthLoginMode mode) {
    _codeController.clear();
    _passwordController.clear();
    _controller.switchLoginMode(mode);
  }

  void _submitLogin(AuthViewState state) {
    if (state.loginMode == AuthLoginMode.smsCode) {
      _controller.loginWithSms(_phoneController.text, _codeController.text);
      return;
    }

    _controller.loginWithPassword(
      _phoneController.text,
      _passwordController.text,
    );
  }

  void _clearTransientFields() {
    _codeController.clear();
    _passwordController.clear();
    _confirmPasswordController.clear();
  }
}

class _AuthBackdrop extends StatelessWidget {
  const _AuthBackdrop();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -120,
            right: -80,
            child: Container(
              width: 360,
              height: 360,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0x553FC7FF), Color(0x00132A38)],
                ),
              ),
            ),
          ),
          Positioned(
            left: -140,
            bottom: -110,
            child: Container(
              width: 320,
              height: 320,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0x2222F0FF), Color(0x0003070B)],
                ),
              ),
            ),
          ),
          Positioned.fill(child: CustomPaint(painter: _AuthLinePainter())),
        ],
      ),
    );
  }
}

class _AuthLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x18D1EEFF)
      ..strokeWidth = 1;
    final x = size.width * 0.72;
    canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    canvas.drawLine(
      Offset(0, size.height * 0.78),
      Offset(size.width, size.height * 0.78),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
