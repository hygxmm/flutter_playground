import 'package:flutter/material.dart';

import '../controller/conversation_controller.dart';
import '../repositories/conversation_repository.dart';
import '../widgets/conversation_state_view.dart';

class ConversationPage extends StatefulWidget {
  const ConversationPage({super.key, required this.repository});

  final ConversationRepositoryClient repository;

  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  late final ConversationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ConversationController(repository: widget.repository);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111111),
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 18,
        title: const Text(
          '会话列表',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            return ConversationStateView(
              state: _controller.state,
              onRetry: _controller.load,
            );
          },
        ),
      ),
    );
  }
}
