import 'package:flutter/material.dart';

import '../controller/heartbeat_controller.dart';
import '../repositories/heartbeat_repository.dart';
import '../widgets/heartbeat_action_panel.dart';
import '../widgets/heartbeat_log_panel.dart';
import '../widgets/heartbeat_status_card.dart';

class HeartbeatPage extends StatefulWidget {
  const HeartbeatPage({
    super.key,
    required this.repository,
    this.reconnectDelay = const Duration(seconds: 2),
  });

  final HeartbeatRepositoryClient repository;
  final Duration reconnectDelay;

  @override
  State<HeartbeatPage> createState() => _HeartbeatPageState();
}

class _HeartbeatPageState extends State<HeartbeatPage> {
  late final HeartbeatController _controller;
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _controller = HeartbeatController(
      repository: widget.repository,
      reconnectDelay: widget.reconnectDelay,
    );
    _textController = TextEditingController()..addListener(_handleTextChanged);
    _controller.start();
  }

  @override
  void dispose() {
    _textController
      ..removeListener(_handleTextChanged)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleTextChanged() {
    setState(() {});
  }

  Future<void> _sendMessage() async {
    await _controller.sendMessage(_textController.text);
    _textController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('心跳通信')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) {
              final state = _controller.state;

              return Column(
                children: [
                  HeartbeatStatusCard(state: state),
                  const SizedBox(height: 16),
                  HeartbeatActionPanel(
                    state: state,
                    textController: _textController,
                    onConnect: _controller.start,
                    onDisconnect: _controller.disconnect,
                    onSend: _sendMessage,
                    onClearLogs: _controller.clearLogs,
                  ),
                  const SizedBox(height: 16),
                  Expanded(child: HeartbeatLogPanel(logs: state.logs)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
