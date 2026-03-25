import 'package:flutter/foundation.dart';

import '../repositories/conversation_repository.dart';
import 'conversation_view_state.dart';

class ConversationController extends ChangeNotifier {
  ConversationController({required ConversationRepositoryClient repository})
    : _repository = repository;

  final ConversationRepositoryClient _repository;

  ConversationViewState _state = const ConversationViewState.loading();

  ConversationViewState get state => _state;

  Future<void> load() async {
    _state = const ConversationViewState.loading();
    notifyListeners();

    try {
      final conversations = await _repository.fetchConversations();
      if (conversations.isEmpty) {
        _state = const ConversationViewState.empty();
      } else {
        _state = ConversationViewState.success(conversations);
      }
    } catch (_) {
      _state = const ConversationViewState.error('会话加载失败，请稍后重试。');
    }

    notifyListeners();
  }
}
