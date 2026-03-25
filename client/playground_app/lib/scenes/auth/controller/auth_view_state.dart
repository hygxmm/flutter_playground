import '../entities/auth_user_profile.dart';

enum AuthStage { checkingSession, login, profile }

class AuthViewState {
  const AuthViewState({
    required this.stage,
    this.isSendingCode = false,
    this.isSubmitting = false,
    this.countdownSeconds = 0,
    this.debugSmsCode,
    this.errorMessage,
    this.profile,
  });

  const AuthViewState.checkingSession()
    : this(stage: AuthStage.checkingSession);

  const AuthViewState.login({
    bool isSendingCode = false,
    bool isSubmitting = false,
    int countdownSeconds = 0,
    String? debugSmsCode,
    String? errorMessage,
  }) : this(
         stage: AuthStage.login,
         isSendingCode: isSendingCode,
         isSubmitting: isSubmitting,
         countdownSeconds: countdownSeconds,
         debugSmsCode: debugSmsCode,
         errorMessage: errorMessage,
       );

  const AuthViewState.profile(AuthUserProfile profile)
    : this(stage: AuthStage.profile, profile: profile);

  final AuthStage stage;
  final bool isSendingCode;
  final bool isSubmitting;
  final int countdownSeconds;
  final String? debugSmsCode;
  final String? errorMessage;
  final AuthUserProfile? profile;

  AuthViewState copyWith({
    AuthStage? stage,
    bool? isSendingCode,
    bool? isSubmitting,
    int? countdownSeconds,
    Object? debugSmsCode = _sentinel,
    Object? errorMessage = _sentinel,
    Object? profile = _sentinel,
  }) {
    return AuthViewState(
      stage: stage ?? this.stage,
      isSendingCode: isSendingCode ?? this.isSendingCode,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      countdownSeconds: countdownSeconds ?? this.countdownSeconds,
      debugSmsCode: debugSmsCode == _sentinel
          ? this.debugSmsCode
          : debugSmsCode as String?,
      errorMessage: errorMessage == _sentinel
          ? this.errorMessage
          : errorMessage as String?,
      profile: profile == _sentinel
          ? this.profile
          : profile as AuthUserProfile?,
    );
  }

  static const Object _sentinel = Object();
}
