import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_theme.dart';

class InvoiceAdopsiScreen extends StatelessWidget {
  final Map<String, dynamic> application;

  const InvoiceAdopsiScreen({super.key, required this.application});

  String _rupiah(dynamic raw) {
    final amount = int.tryParse(raw?.toString() ?? '') ?? 0;
    return 'Rp ${amount.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
        )}';
  }

  void _copyInvoice(BuildContext context, String invoice) {
    Clipboard.setData(ClipboardData(text: invoice));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Nomor invoice disalin.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final invoice = (application['invoice_number'] ?? '-').toString();
    final amount = int.tryParse(application['ongkir']?.toString() ?? '') ?? 0;
    final noFee = amount == 0;
    final paymentMethod = noFee
        ? 'Tidak ada pembayaran (ambil di shelter)'
        : (application['metode_pembayaran_adopsi'] ??
                application['metode_bayar_ongkir'] ??
                'Transfer/QRIS')
            .toString();

    return Scaffold(
      backgroundColor: AppTheme.bgSoftBlueTop,
      appBar: AppBar(
        title: const Text('Invoice Adopsi'),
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
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.badgeSoftYellow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'INVOICE SIMULASI — QRIS tidak memproses uang sungguhan',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.orangeAction,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppTheme.tealActive,
                      size: 30,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'INVOICE ADOPSI TERCATAT',
                        style: TextStyle(
                          color: AppTheme.tealActive,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: invoice == '-'
                          ? null
                          : () => _copyInvoice(context, invoice),
                      icon: const Icon(Icons.copy_rounded),
                      tooltip: 'Salin nomor invoice',
                    ),
                  ],
                ),
                const Divider(height: 30),
                _InvoiceRow(label: 'No. Invoice', value: invoice),
                _InvoiceRow(
                  label: 'Nama hewan',
                  value: (application['nama_hewan'] ?? '-').toString(),
                ),
                _InvoiceRow(
                  label: 'Metode serah terima',
                  value: (application['metode_serah_terima'] ?? '-').toString(),
                ),
                if ((application['metode_serah_terima'] ?? '').toString() ==
                    'Diantar ke Rumah')
                  _InvoiceRow(
                    label: 'Alamat pengiriman',
                    value:
                        (application['alamat_pengantaran'] ?? '-').toString(),
                  ),
                _InvoiceRow(
                  label: 'Tanggal serah terima',
                  value:
                      (application['tanggal_serah_terima'] ?? '-').toString(),
                ),
                _InvoiceRow(
                  label: 'Metode pembayaran',
                  value: paymentMethod,
                ),
                const Divider(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Ongkir',
                      style: TextStyle(
                        color: AppTheme.navyPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _rupiah(amount),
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
                  'Tidak ada biaya adopsi tetap. Invoice hanya mencatat ongkir '
                  'yang ditetapkan shelter, atau Rp 0 jika hewan diambil langsung.',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
                if (application['status'] != 'Selesai') ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.badgeSoftBlue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Sertifikat adopsi tersedia setelah serah terima dinyatakan selesai oleh shelter.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.navyPrimary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SertifikatAdopsiScreen extends StatelessWidget {
  final Map<String, dynamic> application;

  const SertifikatAdopsiScreen({super.key, required this.application});

  @override
  Widget build(BuildContext context) {
    final certificateNumber =
        (application['nomor_sertifikat'] ?? '-').toString();
    return Scaffold(
      backgroundColor: AppTheme.bgSoftBlueTop,
      appBar: AppBar(
        title: const Text('Sertifikat Adopsi'),
        backgroundColor: AppTheme.bgSoftBlueTop,
        foregroundColor: AppTheme.navyPrimary,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.orangeAction, width: 2),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.workspace_premium_rounded,
                  size: 58,
                  color: AppTheme.orangeAction,
                ),
                const SizedBox(height: 10),
                const Text(
                  'SERTIFIKAT ADOPSI',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.navyPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  certificateNumber,
                  style: const TextStyle(
                    color: AppTheme.tealActive,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Divider(height: 32),
                const Text(
                  'Dengan ini Shelter Pawlie menyatakan bahwa',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textMuted),
                ),
                const SizedBox(height: 8),
                Text(
                  (application['nama_pemilik'] ?? 'Adopter Pawlie').toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.navyPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'telah menyelesaikan proses adopsi dan menjadi keluarga baru bagi',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textMuted),
                ),
                const SizedBox(height: 8),
                Text(
                  (application['nama_hewan'] ?? 'Hewan Pawlie').toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppTheme.orangeAction,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Tanggal serah terima: '
                  '${application['tanggal_selesai'] ?? application['tanggal_serah_terima'] ?? '-'}',
                  style: const TextStyle(
                    color: AppTheme.navyPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Terima kasih telah memberikan rumah yang aman dan penuh kasih. '
                  'Sertifikat ini merupakan bukti digital dari proses adopsi di Pawlie Shelter.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InvoiceRow extends StatelessWidget {
  final String label;
  final String value;

  const _InvoiceRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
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
