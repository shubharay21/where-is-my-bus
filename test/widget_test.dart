import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:where_is_my_bus/src/app/app.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('WhereIsMyBusApp requires Sign Up before Sign In', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const WhereIsMyBusApp());
    await tester.pumpAndSettle();

    expect(find.text('Where Is My Bus'), findsOneWidget);
    expect(find.text('SEND OTP TO SIGN IN'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '9876500001');
    await tester.tap(find.text('SEND OTP TO SIGN IN'));
    await tester.pumpAndSettle();

    expect(find.text('Account not found. Please Sign Up first.'), findsOneWidget);

    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    expect(find.text('SEND OTP TO SIGN UP'), findsOneWidget);
  });
}
