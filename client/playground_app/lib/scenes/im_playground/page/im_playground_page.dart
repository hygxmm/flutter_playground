import 'package:flutter/material.dart';

import '../../auth/repositories/auth_repository.dart';
import '../../chat_room/controller/chat_room_controller.dart';
import '../../chat_room/repositories/chat_room_repository.dart';
import '../controller/im_playground_controller.dart';
import '../controller/im_playground_view_state.dart';
import '../widgets/im_login_view.dart';
import '../widgets/im_shell_page.dart';

class ImPlaygroundPage extends StatefulWidget {
  const ImPlaygroundPage({
    super.key,
    required this.authRepository,
    required this.chatRoomRepository,
  });

  final AuthRepositoryClient authRepository;
  final ChatRoomRepositoryClient chatRoomRepository;

  @override
  State<ImPlaygroundPage> createState() => _ImPlaygroundPageState();
}

class _ImPlaygroundPageState extends State<ImPlaygroundPage> {
  late final ImPlaygroundController _controller;
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  ChatRoomController? _chatRoomController;

  @override
  void initState() {
    super.initState();
    final controller = ImPlaygroundController(
      repository: widget.authRepository,
    );
    controller.addListener(_handleControllerChanged);
    _controller = controller;
    _controller.initialize();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    _controller
      ..removeListener(_handleControllerChanged)
      ..dispose();
    _chatRoomController?.dispose();
    super.dispose();
  }

  Future<void> _handleLogout() async {
    _chatRoomController?.dispose();
    _chatRoomController = null;
    _codeController.clear();
    await _controller.logout();
  }

  void _handleControllerChanged() {
    final state = _controller.state;
    if (state.stage == ImPlaygroundStage.ready && _chatRoomController == null) {
      final controller = ChatRoomController(
        repository: widget.chatRoomRepository,
      );
      _chatRoomController = controller;
      controller.start();
      return;
    }

    if (state.stage != ImPlaygroundStage.ready && _chatRoomController != null) {
      _chatRoomController?.dispose();
      _chatRoomController = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final state = _controller.state;
        return switch (state.stage) {
          ImPlaygroundStage.checkingSession => const Scaffold(
            backgroundColor: Color(0xFFF2F2F2),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFF07C160)),
            ),
          ),
          ImPlaygroundStage.login => ImLoginView(
            state: state,
            phoneController: _phoneController,
            codeController: _codeController,
            onSendCode: () => _controller.sendSmsCode(_phoneController.text),
            onLogin: () =>
                _controller.login(_phoneController.text, _codeController.text),
          ),
          ImPlaygroundStage.ready => ImShellPage(
            state: state,
            profile: state.profile!,
            chatRoomController:
                _chatRoomController ?? (throw StateError('聊天室控制器应在登录后初始化。')),
            onTabSelected: _controller.switchTab,
            onLogout: _handleLogout,
          ),
        };
      },
    );
  }
}
