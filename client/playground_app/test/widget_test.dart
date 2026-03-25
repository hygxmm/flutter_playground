import 'package:flutter_test/flutter_test.dart';
import 'package:flash_im_playground/app/playground_app.dart';

void main() {
  testWidgets('游乐场启动后展示样例目录', (tester) async {
    await tester.pumpWidget(const PlaygroundApp());

    expect(find.text('Flash IM Playground'), findsOneWidget);
    expect(find.text('应用更新系统'), findsOneWidget);
    expect(find.text('用户认证'), findsOneWidget);
    expect(find.text('聊天室整合演示'), findsOneWidget);
    expect(find.text('Theme Preview'), findsOneWidget);
    expect(find.text('烟花秀'), findsOneWidget);
    expect(find.text('会话列表页'), findsOneWidget);
    expect(find.text('心跳通信'), findsOneWidget);

    await tester.tap(find.text('烟花秀'));
    await tester.pumpAndSettle();

    expect(find.text('点击夜空，点燃这一刻'), findsOneWidget);
  });
}
