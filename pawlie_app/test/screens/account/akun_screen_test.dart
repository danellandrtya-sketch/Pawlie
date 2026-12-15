import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlie_app/models/user_session.dart';
import 'package:pawlie_app/screens/account/akun_screen.dart';

void main() {
  testWidgets('profile card opens the edit-name form', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AkunScreen(
          user: const UserSession(
            id: 7,
            nama: 'Nadia',
            email: 'nadia@example.com',
            isGuest: false,
          ),
          onUserUpdated: (_) {},
        ),
      ),
    );

    await tester.tap(find.text('Ketuk untuk mengedit nama'));
    await tester.pumpAndSettle();

    expect(find.text('Edit nama akun'), findsOneWidget);
    expect(find.text('Kata sandi saat ini'), findsOneWidget);
  });
}
