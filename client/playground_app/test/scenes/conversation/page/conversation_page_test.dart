import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/conversation/entities/conversation_item.dart';
import 'package:flash_im_playground/scenes/conversation/page/conversation_page.dart';
import 'package:flash_im_playground/scenes/conversation/repositories/conversation_repository.dart';

void main() {
  testWidgets('会话页首屏显示骨架并在成功后渲染列表', (tester) async {
    final completer = Completer<List<ConversationItem>>();
    final repository = _PageFakeConversationRepository(
      loader: () => completer.future,
    );

    await tester.pumpWidget(
      MaterialApp(home: ConversationPage(repository: repository)),
    );

    expect(find.byKey(const Key('conversation-skeleton-list')), findsOneWidget);

    completer.complete(const [
      ConversationItem(
        title: '模拟会话 1',
        lastMessage: '这是第 1 条会话的最后一条消息',
        time: '2026-03-18 08:00',
      ),
    ]);

    await tester.pumpAndSettle();

    expect(find.text('模拟会话 1'), findsOneWidget);
    expect(find.text('这是第 1 条会话的最后一条消息'), findsOneWidget);
  });

  testWidgets('会话页失败后支持重试并重新显示骨架', (tester) async {
    var requestCount = 0;
    final retryCompleter = Completer<List<ConversationItem>>();
    final repository = _PageFakeConversationRepository(
      loader: () async {
        requestCount += 1;
        if (requestCount == 1) {
          throw Exception('network error');
        }

        return retryCompleter.future;
      },
    );

    await tester.pumpWidget(
      MaterialApp(home: ConversationPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('加载失败'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);

    await tester.tap(find.text('重试'));
    await tester.pump();

    expect(find.byKey(const Key('conversation-skeleton-list')), findsOneWidget);

    retryCompleter.complete(const [
      ConversationItem(
        title: '模拟会话 2',
        lastMessage: '这是第 2 条会话的最后一条消息',
        time: '2026-03-18 08:30',
      ),
    ]);

    await tester.pumpAndSettle();

    expect(find.text('模拟会话 2'), findsOneWidget);
  });
}

class _PageFakeConversationRepository implements ConversationRepositoryClient {
  _PageFakeConversationRepository({required this.loader});

  final Future<List<ConversationItem>> Function() loader;

  @override
  Future<List<ConversationItem>> fetchConversations() {
    return loader();
  }
}
