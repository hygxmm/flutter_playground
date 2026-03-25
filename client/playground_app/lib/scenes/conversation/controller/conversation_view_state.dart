import '../entities/conversation_item.dart';

enum ConversationViewStatus { loading, success, empty, error }

class ConversationViewState {
  const ConversationViewState({
    required this.status,
    this.items = const [],
    this.errorMessage,
  });

  const ConversationViewState.loading()
    : this(status: ConversationViewStatus.loading);

  const ConversationViewState.success(List<ConversationItem> items)
    : this(status: ConversationViewStatus.success, items: items);

  const ConversationViewState.empty()
    : this(status: ConversationViewStatus.empty);

  const ConversationViewState.error(String message)
    : this(status: ConversationViewStatus.error, errorMessage: message);

  final ConversationViewStatus status;
  final List<ConversationItem> items;
  final String? errorMessage;
}
