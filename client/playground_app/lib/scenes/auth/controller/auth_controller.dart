import 'dart:async';

import 'package:flutter/foundation.dart';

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

  Future<void> login(String phone, String code) async {
    final normalizedPhone = phone.trim();
    final normalizedCode = code.trim();
    final validationError = _validateCredentials(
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
      final profile = await _repository.login(normalizedPhone, normalizedCode);
      _countdownTimer?.cancel();
      _state = AuthViewState.profile(profile);
    } catch (_) {
      _state = _state.copyWith(
        isSubmitting: false,
        errorMessage: '登录失败，请检查验证码后重试。',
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
      _state = AuthViewState.profile(profile);
    } catch (_) {
      await _repository.logout();
      _state = const AuthViewState.login(errorMessage: '登录状态已失效，请重新登录。');
    }

    notifyListeners();
  }

  String? _validateCredentials({required String phone, required String code}) {
    final phoneError = _validatePhone(phone);
    if (phoneError != null) {
      return phoneError;
    }

    if (code.length != 6) {
      return '请输入 6 位验证码。';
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

  void _showLoginError(String message) {
    _state = _state.copyWith(errorMessage: message);
    notifyListeners();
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
