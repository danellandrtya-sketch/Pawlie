import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

class InvoiceDonasiScreen extends StatelessWidget {
  final Map<String, dynamic> invoiceData;

  const InvoiceDonasiScreen({super.key, required this.invoiceData});

  String _rupiah(dynamic raw) {
    final amount = int.tryParse(
          raw?.toString().replaceAll(RegExp(r'[^0-9]'), '') ?? '0',
        ) ??
        0;
    return 'Rp ${amount.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
        )}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgSoftBlueTop,
      appBar: AppBar(
        title: const Text('Invoice Donasi'),
        backgroundColor: AppTheme.bgSoftBlueTop,
        foregroundColor: AppTheme.navyPrimary,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.badgeSoftYellow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'INVOICE SIMULASI — tidak ada uang sungguhan yang diproses',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.orangeAction,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Row(
                  children: [
                    Icon(Icons.check_circle_rounded,
                        color: AppTheme.tealActive, size: 30),
                    SizedBox(width: 10),
                    Text(
                      'DONASI BERHASIL',
                      style: TextStyle(
                        color: AppTheme.tealActive,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 32),
                _InvoiceLine(
                  label: 'No. Invoice',
                  value: (invoiceData['invoice_number'] ?? '-').toString(),
                ),
                _InvoiceLine(
                  label: 'Kampanye',
                  value: (invoiceData['nama_kampanye'] ?? '-').toString(),
                ),
                _InvoiceLine(
                  label: 'Donatur',
                  value: (invoiceData['nama_donatur'] ?? '-').toString(),
                ),
                _InvoiceLine(
                  label: 'Metode',
                  value: (invoiceData['metode_pembayaran'] ?? '-').toString(),
                ),
                const Divider(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Donasi',
                      style: TextStyle(
                        color: AppTheme.navyPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _rupiah(invoiceData['nominal']),
                      style: const TextStyle(
                        color: AppTheme.orangeAction,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Terima kasih telah membantu Pawlie Shelter.',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InvoiceLine extends StatelessWidget {
  final String label;
  final String value;

  const _InvoiceLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 12.5),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: AppTheme.navyPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
