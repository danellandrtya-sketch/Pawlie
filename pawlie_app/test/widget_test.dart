import 'package:flutter_test/flutter_test.dart';
import 'package:pawlie_app/main.dart';

void main() {
  testWidgets('Onboarding Pawlie tampil', (WidgetTester tester) async {
    await tester.pumpWidget(const PawlieApp());
    expect(find.text('Pawlie App'), findsOneWidget);
  });
}