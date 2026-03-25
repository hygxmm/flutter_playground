import 'package:flutter/material.dart';

import '../entities/conversation_item.dart';
import 'conversation_list_item.dart';

class ConversationListView extends StatelessWidget {
  const ConversationListView({super.key, required this.items});

  final List<ConversationItem> items;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(
        height: 1,
        indent: 86,
        thickness: 0.6,
        color: Color(0xFFF1F1F1),
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return KeyedSubtree(
          key: ValueKey('conversation-item-${item.title}'),
          child: ConversationListItem(item: item),
        );
      },
    );
  }
}
