import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im/main.dart';

void main() {
  testWidgets('应用启动后展示庆典首页', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('环境终于就绪，\n准备开始正式开发。'), findsOneWidget);
    expect(find.text('烟花秀'), findsNothing);
  });
}
