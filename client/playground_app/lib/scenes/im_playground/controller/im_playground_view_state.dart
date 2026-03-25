import '../../auth/entities/auth_user_profile.dart';

enum ImPlaygroundStage { checkingSession, login, ready }

class ImPlaygroundViewState {
  const ImPlaygroundViewState({
    required this.stage,
    this.profile,
    this.currentTabIndex = 0,
    this.isSendingCode = false,
    this.isSubmitting = false,
    this.countdownSeconds = 0,
    this.debugSmsCode,
    this.errorMessage,
  });

  const ImPlaygroundViewState.checkingSession()
    : this(stage: ImPlaygroundStage.checkingSession);

  const ImPlaygroundViewState.login({
    bool isSendingCode = false,
    bool isSubmitting = false,
    int countdownSeconds = 0,
    String? debugSmsCode,
    String? errorMessage,
  }) : this(
         stage: ImPlaygroundStage.login,
         isSendingCode: isSendingCode,
         isSubmitting: isSubmitting,
         countdownSeconds: countdownSeconds,
         debugSmsCode: debugSmsCode,
         errorMessage: errorMessage,
       );

  const ImPlaygroundViewState.ready(
    AuthUserProfile profile, {
    int currentTabIndex = 0,
  }) : this(
         stage: ImPlaygroundStage.ready,
         profile: profile,
         currentTabIndex: currentTabIndex,
       );

  final ImPlaygroundStage stage;
  final AuthUserProfile? profile;
  final int currentTabIndex;
  final bool isSendingCode;
  final bool isSubmitting;
  final int countdownSeconds;
  final String? debugSmsCode;
  final String? errorMessage;

  ImPlaygroundViewState copyWith({
    ImPlaygroundStage? stage,
    Object? profile = _sentinel,
    int? currentTabIndex,
    bool? isSendingCode,
    bool? isSubmitting,
    int? countdownSeconds,
    Object? debugSmsCode = _sentinel,
    Object? errorMessage = _sentinel,
  }) {
    return ImPlaygroundViewState(
      stage: stage ?? this.stage,
      profile: profile == _sentinel
          ? this.profile
          : profile as AuthUserProfile?,
      currentTabIndex: currentTabIndex ?? this.currentTabIndex,
      isSendingCode: isSendingCode ?? this.isSendingCode,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      countdownSeconds: countdownSeconds ?? this.countdownSeconds,
      debugSmsCode: debugSmsCode == _sentinel
          ? this.debugSmsCode
          : debugSmsCode as String?,
      errorMessage: errorMessage == _sentinel
          ? this.errorMessage
          : errorMessage as String?,
    );
  }

  static const Object _sentinel = Object();
}
