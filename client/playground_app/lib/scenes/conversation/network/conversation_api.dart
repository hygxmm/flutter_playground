import 'package:dio/dio.dart';

import 'playground_api_config.dart';

abstract class ConversationApiClient {
  Future<List<dynamic>> fetchConversationList();
}

class ConversationApi implements ConversationApiClient {
  ConversationApi({
    Dio? dio,
    PlaygroundApiConfig config = const PlaygroundApiConfig(),
  }) : _dio = dio ?? Dio(BaseOptions(baseUrl: config.baseUrl));

  final Dio _dio;

  @override
  Future<List<dynamic>> fetchConversationList() async {
    final response = await _dio.get<dynamic>('/conversation');
    final data = response.data;

    if (data is! List) {
      throw const FormatException('Conversation API 响应根节点必须是 List。');
    }

    return data;
  }
}
