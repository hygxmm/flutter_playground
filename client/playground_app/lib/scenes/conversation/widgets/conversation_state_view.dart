import 'package:flutter/material.dart';

import '../controller/conversation_view_state.dart';
import 'conversation_list_view.dart';
import 'conversation_loading_list.dart';

class ConversationStateView extends StatelessWidget {
  const ConversationStateView({
    super.key,
    required this.state,
    required this.onRetry,
  });

  final ConversationViewState state;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    switch (state.status) {
      case ConversationViewStatus.loading:
        return const ConversationLoadingList();
      case ConversationViewStatus.success:
        return ConversationListView(items: state.items);
      case ConversationViewStatus.empty:
        return const _ConversationEmptyView();
      case ConversationViewStatus.error:
        return _ConversationErrorView(
          message: state.errorMessage ?? '会话加载失败，请稍后重试。',
          onRetry: onRetry,
        );
    }
  }
}

class _ConversationEmptyView extends StatelessWidget {
  const _ConversationEmptyView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        '暂时还没有会话数据',
        style: TextStyle(
          color: Color(0xFF8F8F8F),
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _ConversationErrorView extends StatelessWidget {
  const _ConversationErrorView({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.chat_bubble_outline_rounded,
              size: 38,
              color: Color(0xFFB3B3B3),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF7A7A7A),
                fontSize: 15,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF15C466),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 12,
                ),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('重试'),
            ),
          ],
        ),
      ),
    );
  }
}
