import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlie_app/screens/donation/detail_donasi_screen.dart';

void main() {
  testWidgets('donation form fits a narrow phone layout', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: DetailDonasiScreen(
          campaign: {
            'id': '1',
            'judul': 'Bantu Pawlie Shelter',
            'kategori': 'Operasional Shelter',
            'deskripsi': 'Dukungan untuk kebutuhan hewan.',
            'target_dana': 5000000,
            'dana_terkumpul': 2400000,
          },
          isGuest: false,
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Metode Pembayaran'), findsOneWidget);
  });
}
