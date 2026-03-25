import 'dart:async';

import 'package:flutter/foundation.dart';

import '../entities/auth_login_session.dart';
import '../repositories/auth_repository.dart';
import 'auth_view_state.dart';

class AuthController extends ChangeNotifier {
  AuthController({required AuthRepositoryClient repository})
    : _repository = repository;

  final AuthRepositoryClient _repository;

  AuthViewState _state = const AuthViewState.checkingSession();
  Timer? _countdownTimer;

  AuthViewState get state => _state;

  Future<void> initialize() async {
    _state = const AuthViewState.checkingSession();
    notifyListeners();

    if (await _repository.hasSession()) {
      await _loadProfile();
      return;
    }

    _state = const AuthViewState.login();
    notifyListeners();
  }

  void switchLoginMode(AuthLoginMode mode) {
    if (_state.stage != AuthStage.login || _state.loginMode == mode) {
      return;
    }

    _state = _state.copyWith(
      loginMode: mode,
      errorMessage: null,
      debugSmsCode: mode == AuthLoginMode.smsCode ? _state.debugSmsCode : null,
    );
    notifyListeners();
  }

  Future<void> loginWithSms(String phone, String code) async {
    final normalizedPhone = phone.trim();
    final normalizedCode = code.trim();
    final validationError = _validateSmsCredentials(
      phone: normalizedPhone,
      code: normalizedCode,
    );
    if (validationError != null) {
      _showLoginError(validationError);
      return;
    }

    _state = _state.copyWith(isSubmitting: true, errorMessage: null);
    notifyListeners();

    try {
      final session = await _repository.loginWithSms(
        normalizedPhone,
        normalizedCode,
      );
      _countdownTimer?.cancel();
      _state = _resolveAuthenticatedState(session);
    } catch (_) {
      _state = _state.copyWith(
        isSubmitting: false,
        errorMessage: '登录失败，请检查验证码后重试。',
      );
    }

    notifyListeners();
  }

  Future<void> loginWithPassword(String phone, String password) async {
    final normalizedPhone = phone.trim();
    final normalizedPassword = password.trim();
    final validationError = _validatePasswordLogin(
      phone: normalizedPhone,
      password: normalizedPassword,
    );
    if (validationError != null) {
      _showLoginError(validationError);
      return;
    }

    _state = _state.copyWith(isSubmitting: true, errorMessage: null);
    notifyListeners();

    try {
      final session = await _repository.loginWithPassword(
        normalizedPhone,
        normalizedPassword,
      );
      _countdownTimer?.cancel();
      _state = _resolveAuthenticatedState(session);
    } catch (_) {
      _state = _state.copyWith(
        isSubmitting: false,
        errorMessage: '密码登录失败，请检查手机号和密码后重试。',
      );
    }

    notifyListeners();
  }

  Future<void> submitPasswordSetup(
    String password,
    String confirmPassword,
  ) async {
    final nextPassword = password.trim();
    final nextConfirmPassword = confirmPassword.trim();
    final validationError = _validateSetPassword(
      password: nextPassword,
      confirmPassword: nextConfirmPassword,
    );
    if (validationError != null) {
      _state = _state.copyWith(errorMessage: validationError);
      notifyListeners();
      return;
    }

    final profile = _state.profile;
    if (profile == null) {
      _state = const AuthViewState.login(errorMessage: '登录态已失效，请重新登录。');
      notifyListeners();
      return;
    }

    _state = _state.copyWith(isSubmitting: true, errorMessage: null);
    notifyListeners();

    try {
      await _repository.setPassword(nextPassword);
      _state = AuthViewState.profile(profile.copyWith(hasPassword: true));
    } catch (_) {
      _state = _state.copyWith(
        isSubmitting: false,
        errorMessage: '设置密码失败，请稍后重试。',
      );
    }

    notifyListeners();
  }

  Future<void> logout() async {
    _countdownTimer?.cancel();
    await _repository.logout();
    _state = const AuthViewState.login();
    notifyListeners();
  }

  Future<void> sendSmsCode(String phone) async {
    final normalizedPhone = phone.trim();
    final phoneError = _validatePhone(normalizedPhone);
    if (phoneError != null) {
      _showLoginError(phoneError);
      return;
    }

    if (_state.isSendingCode || _state.countdownSeconds > 0) {
      return;
    }

    _state = _state.copyWith(isSendingCode: true, errorMessage: null);
    notifyListeners();

    try {
      final code = await _repository.sendSmsCode(normalizedPhone);
      _startCountdown();
      _state = _state.copyWith(
        isSendingCode: false,
        countdownSeconds: 60,
        debugSmsCode: code,
        errorMessage: null,
      );
    } catch (_) {
      _state = _state.copyWith(
        isSendingCode: false,
        errorMessage: '验证码发送失败，请稍后重试。',
      );
    }

    notifyListeners();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await _repository.fetchProfile();
      _state = profile.hasPassword
          ? AuthViewState.profile(profile)
          : AuthViewState.setPassword(profile);
    } catch (_) {
      await _repository.logout();
      _state = const AuthViewState.login(errorMessage: '登录状态已失效，请重新登录。');
    }

    notifyListeners();
  }

  String? _validateSmsCredentials({
    required String phone,
    required String code,
  }) {
    final phoneError = _validatePhone(phone);
    if (phoneError != null) {
      return phoneError;
    }

    if (code.length != 6) {
      return '请输入 6 位验证码。';
    }

    return null;
  }

  String? _validatePasswordLogin({
    required String phone,
    required String password,
  }) {
    final phoneError = _validatePhone(phone);
    if (phoneError != null) {
      return phoneError;
    }

    return _validatePassword(password);
  }

  String? _validateSetPassword({
    required String password,
    required String confirmPassword,
  }) {
    final passwordError = _validatePassword(password);
    if (passwordError != null) {
      return passwordError;
    }

    if (confirmPassword.isEmpty) {
      return '请再次输入密码。';
    }

    if (password != confirmPassword) {
      return '两次输入的密码不一致。';
    }

    return null;
  }

  String? _validatePhone(String phone) {
    final normalizedPhone = phone.trim();
    if (normalizedPhone.isEmpty) {
      return '请输入手机号。';
    }

    final phonePattern = RegExp(r'^1\d{10}$');
    if (!phonePattern.hasMatch(normalizedPhone)) {
      return '请输入合法的 11 位手机号。';
    }

    return null;
  }

  String? _validatePassword(String password) {
    if (password.length < 8 || password.length > 32) {
      return '密码长度需为 8 到 32 位。';
    }

    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(password);
    final hasDigit = RegExp(r'\d').hasMatch(password);
    if (!hasLetter || !hasDigit) {
      return '密码需同时包含字母和数字。';
    }

    return null;
  }

  void _showLoginError(String message) {
    _state = _state.copyWith(errorMessage: message);
    notifyListeners();
  }

  AuthViewState _resolveAuthenticatedState(AuthLoginSession session) {
    if (session.mustSetPassword || !session.profile.hasPassword) {
      return AuthViewState.setPassword(session.profile);
    }

    return AuthViewState.profile(session.profile);
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_state.countdownSeconds <= 1) {
        timer.cancel();
        _state = _state.copyWith(countdownSeconds: 0);
      } else {
        _state = _state.copyWith(countdownSeconds: _state.countdownSeconds - 1);
      }
      notifyListeners();
    });
  }
}
