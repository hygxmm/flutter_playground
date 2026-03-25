import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/conversation/controller/conversation_controller.dart';
import 'package:flash_im_playground/scenes/conversation/controller/conversation_view_state.dart';
import 'package:flash_im_playground/scenes/conversation/entities/conversation_item.dart';
import 'package:flash_im_playground/scenes/conversation/repositories/conversation_repository.dart';

void main() {
  test('ConversationController 加载成功后输出成功状态', () async {
    final controller = ConversationController(
      repository: _FakeConversationRepository.success(const [
        ConversationItem(
          title: '模拟会话 1',
          lastMessage: '这是第 1 条会话的最后一条消息',
          time: '2026-03-18 08:00',
        ),
      ]),
    );

    await controller.load();

    expect(controller.state.status, ConversationViewStatus.success);
    expect(controller.state.items, hasLength(1));
  });

  test('ConversationController 加载空列表后输出空态', () async {
    final controller = ConversationController(
      repository: _FakeConversationRepository.success(const []),
    );

    await controller.load();

    expect(controller.state.status, ConversationViewStatus.empty);
    expect(controller.state.items, isEmpty);
  });

  test('ConversationController 加载失败后输出错误状态', () async {
    final controller = ConversationController(
      repository: _FakeConversationRepository.failure(
        Exception('network error'),
      ),
    );

    await controller.load();

    expect(controller.state.status, ConversationViewStatus.error);
    expect(controller.state.errorMessage, contains('加载失败'));
  });
}

class _FakeConversationRepository implements ConversationRepositoryClient {
  _FakeConversationRepository.success(this.items) : error = null;

  _FakeConversationRepository.failure(this.error) : items = const [];

  final List<ConversationItem> items;
  final Object? error;

  @override
  Future<List<ConversationItem>> fetchConversations() async {
    if (error != null) {
      throw error!;
    }

    return items;
  }
}
