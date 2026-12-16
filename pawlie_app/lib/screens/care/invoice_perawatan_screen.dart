import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_theme.dart';

class InvoicePerawatanScreen extends StatelessWidget {
  final Map<String, dynamic> invoiceData;

  const InvoicePerawatanScreen({super.key, required this.invoiceData});

  String get _rupiah {
    final amount = int.tryParse(
          invoiceData['total_bayar']
                  ?.toString()
                  .replaceAll(RegExp(r'[^0-9]'), '') ??
              '0',
        ) ??
        0;
    final text = amount.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
        );
    return 'Rp $text';
  }

  void _copy(BuildContext context, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Nomor invoice disalin'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final invoiceNumber =
        (invoiceData['invoice_number'] ?? 'INV-PWL-TEMP').toString();
    final serviceName =
        (invoiceData['nama_paket'] ?? 'Layanan Perawatan').toString();
    final petName = (invoiceData['nama_hewan'] ?? '-').toString();
    final schedule =
        '${invoiceData['tanggal_perawatan'] ?? '-'} • ${invoiceData['sesi_jam'] ?? '-'}';
    final paymentMethod = (invoiceData['metode_pembayaran'] ?? '-').toString();

    return Scaffold(
      backgroundColor: AppTheme.bgSoftBlueTop,
      appBar: AppBar(
        title: const Text('Invoice Pembayaran'),
        backgroundColor: AppTheme.bgSoftBlueTop,
        foregroundColor: AppTheme.navyPrimary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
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
              Row(
                children: [
                  const Icon(Icons.check_circle_rounded,
                      color: AppTheme.tealActive, size: 30),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'PEMBAYARAN BERHASIL',
                          style: TextStyle(
                            color: AppTheme.tealActive,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          invoiceNumber,
                          style: const TextStyle(
                            color: AppTheme.navyPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _copy(context, invoiceNumber),
                    icon: const Icon(Icons.copy_rounded),
                    tooltip: 'Salin nomor invoice',
                  ),
                ],
              ),
              const Divider(height: 32),
              _InfoRow(label: 'Layanan', value: serviceName),
              _InfoRow(label: 'Nama hewan', value: petName),
              _InfoRow(label: 'Jadwal', value: schedule),
              _InfoRow(label: 'Metode pembayaran', value: paymentMethod),
              const Divider(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Dibayar',
                    style: TextStyle(
                      color: AppTheme.navyPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    _rupiah,
                    style: const TextStyle(
                      color: AppTheme.orangeAction,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.badgeSoftBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Jadwal perawatan telah tercatat. Detail juga tersedia di notifikasi dan aktivitas booking.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.navyPrimary,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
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
