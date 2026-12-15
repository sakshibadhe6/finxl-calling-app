import 'package:flutter_test/flutter_test.dart';
import 'package:finxl_calling/app.dart';

void main() {
  testWidgets('FinXL Calling login screen opens', (WidgetTester tester) async {
    await tester.pumpWidget(const FinXLCallingApp());

    expect(find.text('FinXL Calling'), findsOneWidget);
    expect(find.text('Sign in to continue'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });
}
