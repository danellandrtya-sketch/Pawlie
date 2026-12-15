import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlie_app/widgets/dummy_payment_checkout.dart';

void main() {
  testWidgets('dummy checkout clearly labels the simulated payment', (
    tester,
  ) async {
    Map<String, dynamic>? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showDummyPaymentCheckout(
                  context: context,
                  reference: 'DON-42',
                  paymentMethod: 'QRIS',
                  amount: 50000,
                  onCheckPayment: () async => {'invoice_number': 'INV-42'},
                );
              },
              child: const Text('Open checkout'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open checkout'));
    await tester.pumpAndSettle();

    expect(find.text('MODE DEMO — tidak memproses uang sungguhan'),
        findsOneWidget);
    expect(find.text('QR referensi demo (bukan QRIS bank)'), findsOneWidget);
    expect(find.text('Berlaku 15:00'), findsOneWidget);

    await tester.tap(find.text('Simulasikan Pembayaran Berhasil'));
    await tester.pumpAndSettle();

    expect(result?['invoice_number'], 'INV-42');
  });
}
