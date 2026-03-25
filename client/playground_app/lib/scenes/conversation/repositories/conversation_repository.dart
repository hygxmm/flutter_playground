import '../entities/conversation_item.dart';
import '../network/conversation_api.dart';

abstract class ConversationRepositoryClient {
  Future<List<ConversationItem>> fetchConversations();
}

class ConversationRepository implements ConversationRepositoryClient {
  ConversationRepository({required ConversationApiClient api}) : _api = api;

  final ConversationApiClient _api;

  @override
  Future<List<ConversationItem>> fetchConversations() async {
    final items = await _api.fetchConversationList();

    return items.map(_mapItem).toList(growable: false);
  }

  ConversationItem _mapItem(dynamic item) {
    if (item is Map<String, dynamic>) {
      return ConversationItem.fromJson(item);
    }

    if (item is Map) {
      return ConversationItem.fromJson(Map<String, dynamic>.from(item));
    }

    throw const FormatException('Conversation 列表项必须是 JSON 对象。');
  }
}
