import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlie_app/screens/adoption/detail_hewan_screen.dart';

void main() {
  testWidgets('pet details can open the shelter visit scheduler', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DetailHewanScreen(
          pet: {
            'id': '7',
            'nama': 'Milo',
            'kategori': 'Anjing',
            'foto': '',
          },
          isGuest: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final visitButton = find.text('Jadwalkan Kunjungan Shelter');
    await tester.ensureVisible(visitButton);
    await tester.tap(visitButton);
    await tester.pumpAndSettle();

    expect(find.text('Jadwal Kunjungan'), findsOneWidget);
  });
}
