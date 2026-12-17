import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/src/app/app.dart';

void main() {
  testWidgets('WhereIsMyBusApp signs in Passenger and opens live bus timeline', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const WhereIsMyBusApp());
    await tester.pumpAndSettle();

    expect(find.text('Where Is My Bus'), findsOneWidget);
    expect(find.text('DEMO PASSENGER SIGN IN'), findsOneWidget);

    await tester.tap(find.text('DEMO PASSENGER SIGN IN'));
    await tester.pumpAndSettle();

    expect(find.text('45B'), findsOneWidget);

    await tester.tap(find.text('45B'));
    await tester.pumpAndSettle();

    expect(find.text('LIVE ROUTE TIMELINE'), findsOneWidget);
    expect(find.text('Howrah Station'), findsOneWidget);
    expect(find.text('Salt Lake Sec V'), findsOneWidget);
  });
}
