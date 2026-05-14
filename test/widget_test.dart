import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('App should show login page', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('记账'), findsOneWidget);
    expect(find.text('登录'), findsOneWidget);
    expect(find.text('没有账号？去注册'), findsOneWidget);
  });
}
