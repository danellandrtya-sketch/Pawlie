import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlie_app/screens/adoption/detail_hewan_screen.dart';

void main() {
  testWidgets('pet photos use a portrait swipeable gallery', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DetailHewanScreen(
          pet: {
            'id': '7',
            'nama': 'Milo',
            'kategori': 'Anjing',
            'foto': 'photo-1',
            'fotos': ['photo-1', 'photo-2'],
          },
          isGuest: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final galleryFinder = find.byKey(const ValueKey('pet-photo-gallery'));
    final gallery = tester.widget<AspectRatio>(galleryFinder);
    expect(gallery.aspectRatio, 4 / 5);
    expect(find.text('1 / 2'), findsOneWidget);

    await tester.fling(
      find.descendant(
        of: galleryFinder,
        matching: find.byType(PageView),
      ),
      const Offset(-700, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.text('2 / 2'), findsOneWidget);
  });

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
