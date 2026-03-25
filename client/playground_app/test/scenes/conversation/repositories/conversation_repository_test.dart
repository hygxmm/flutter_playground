import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/conversation/network/conversation_api.dart';
import 'package:flash_im_playground/scenes/conversation/repositories/conversation_repository.dart';

void main() {
  test('ConversationRepository 会把接口结果映射为实体列表', () async {
    final repository = ConversationRepository(
      api: _FakeConversationApi([
        <String, dynamic>{
          'title': '模拟会话 1',
          'lastMsg': '这是第 1 条会话的最后一条消息',
          'time': '2026-03-18 08:00',
        },
        <String, dynamic>{
          'title': '模拟会话 2',
          'lastMsg': '这是第 2 条会话的最后一条消息',
          'time': '2026-03-18 08:30',
        },
      ]),
    );

    final conversations = await repository.fetchConversations();

    expect(conversations, hasLength(2));
    expect(conversations.first.title, '模拟会话 1');
    expect(conversations.first.lastMessage, '这是第 1 条会话的最后一条消息');
  });
}

class _FakeConversationApi implements ConversationApiClient {
  _FakeConversationApi(this.result);

  final List<dynamic> result;

  @override
  Future<List<dynamic>> fetchConversationList() async {
    return result;
  }
}
