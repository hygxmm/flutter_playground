import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import 'package:flash_im_playground/scenes/conversation/network/conversation_api.dart';

void main() {
  late Dio dio;
  late DioAdapter adapter;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:3001'));
    adapter = DioAdapter(dio: dio);
  });

  test('ConversationApi 能获取会话列表原始数据', () async {
    adapter.onGet(
      '/conversation',
      (server) => server.reply(200, <Map<String, dynamic>>[
        <String, dynamic>{
          'title': '模拟会话 1',
          'lastMsg': '这是第 1 条会话的最后一条消息',
          'time': '2026-03-18 08:00',
        },
      ]),
    );

    final api = ConversationApi(dio: dio);
    final result = await api.fetchConversationList();

    expect(result, hasLength(1));
    expect(result.first, isA<Map<String, dynamic>>());
  });

  test('ConversationApi 在响应根节点不是数组时抛出格式异常', () async {
    adapter.onGet(
      '/conversation',
      (server) => server.reply(200, <String, dynamic>{'message': 'invalid'}),
    );

    final api = ConversationApi(dio: dio);

    await expectLater(
      api.fetchConversationList(),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('List'),
        ),
      ),
    );
  });
}
