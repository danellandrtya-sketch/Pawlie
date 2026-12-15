import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlie_app/screens/visit/jadwal_kunjungan_screen.dart';

void main() {
  testWidgets('shelter visit is for optional in-person viewing',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: JadwalKunjunganScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kunjungan Shelter'), findsWidgets);
    expect(find.textContaining('melihat hewan'), findsOneWidget);
    expect(find.textContaining('survei adopsi'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
