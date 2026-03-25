import 'package:flutter_test/flutter_test.dart';
import 'package:flash_im_playground/scenes/conversation/entities/conversation_item.dart';

void main() {
  test('ConversationItem 能从接口 JSON 解析会话数据', () {
    final item = ConversationItem.fromJson(<String, dynamic>{
      'title': '模拟会话 1',
      'lastMsg': '这是第 1 条会话的最后一条消息',
      'time': '2026-03-18 08:00',
    });

    expect(item.title, '模拟会话 1');
    expect(item.lastMessage, '这是第 1 条会话的最后一条消息');
    expect(item.time, '2026-03-18 08:00');
  });

  test('ConversationItem 在缺少必要字段时抛出格式异常', () {
    expect(
      () => ConversationItem.fromJson(<String, dynamic>{
        'title': '模拟会话 1',
        'time': '2026-03-18 08:00',
      }),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('lastMsg'),
        ),
      ),
    );
  });
}
