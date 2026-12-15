import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/api_config.dart';
import '../../core/app_theme.dart';
import '../../widgets/dummy_payment_checkout.dart';
import '../auth/login_screen.dart';
import 'invoice_donasi_screen.dart';

class DetailDonasiScreen extends StatefulWidget {
  final Map<String, dynamic> campaign;
  final bool isGuest;
  final int? userId;

  const DetailDonasiScreen({
    super.key,
    required this.campaign,
    required this.isGuest,
    this.userId,
  });

  @override
  State<DetailDonasiScreen> createState() => _DetailDonasiScreenState();
}

class _DetailDonasiScreenState extends State<DetailDonasiScreen> {
  final TextEditingController _donorNameController = TextEditingController();
  final TextEditingController _amountController =
      TextEditingController(text: '50000');
  final TextEditingController _messageController = TextEditingController();

  final List<int> _presetAmounts = [25000, 50000, 100000, 250000];
  final List<String> _paymentMethods = [
    'QRIS',
    'Transfer Bank (BCA / Mandiri)',
    'E-Wallet (GoPay / OVO / DANA)',
  ];

  String _selectedPayment = 'QRIS';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _donorNameController.dispose();
    _amountController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  String _formatRupiah(int amount) {
    final str = amount.toString();
    final reg = RegExp(r'\B(?=(\d{3})+(?!\d))');
    return 'Rp ${str.replaceAllMapped(reg, (m) => '.')}';
  }

  Future<void> _submitDonation() async {
    if (widget.isGuest) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }

    final int nominal = int.tryParse(
          _amountController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;
    if (nominal < 10000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nominal donasi minimal Rp 10.000')),
      );
      return;
    }

    final int kampanyeId = int.tryParse('${widget.campaign['id'] ?? 0}') ?? 0;
    final String namaDonatur = _donorNameController.text.trim().isEmpty
        ? 'Donatur Baik'
        : _donorNameController.text.trim();

    setState(() => _isSubmitting = true);
    try {
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/simpan_donasi.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'kampanye_id': kampanyeId,
          'nama_donatur': namaDonatur,
          'nominal': nominal,
          'metode_pembayaran': _selectedPayment,
          'pesan': _messageController.text.trim(),
          'user_id': widget.userId,
        }),
      );

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (res.statusCode == 200 && decoded['status'] == true) {
        final donationId = int.tryParse('${decoded['id'] ?? 0}') ?? 0;
        final paymentResult = await showDummyPaymentCheckout(
          context: context,
          reference: 'DON-$donationId',
          paymentMethod: _selectedPayment,
          amount: nominal,
          onCheckPayment: () async {
            final paymentResponse = await http.post(
              Uri.parse('${ApiConfig.baseUrl}/simpan_donasi.php'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'action': 'confirm_payment',
                'donasi_id': donationId,
              }),
            );
            final paymentDecoded =
                jsonDecode(paymentResponse.body) as Map<String, dynamic>;
            if (paymentResponse.statusCode != 200 ||
                paymentDecoded['status'] != true) {
              throw Exception(
                (paymentDecoded['message'] ?? 'Gagal mengonfirmasi donasi')
                    .toString(),
              );
            }
            return paymentDecoded;
          },
        );
        if (!mounted || paymentResult == null) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => InvoiceDonasiScreen(
              invoiceData: {
                'invoice_number': paymentResult['invoice_number'],
                'nama_kampanye': widget.campaign['judul'],
                'nama_donatur': namaDonatur,
                'metode_pembayaran': _selectedPayment,
                'nominal': nominal,
              },
            ),
          ),
        );
        if (mounted) Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                (decoded['message'] ?? 'Gagal memproses donasi').toString()),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error koneksi donasi: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.campaign;
    final String judul = (c['judul'] ?? 'Kampanye Donasi').toString();
    final String kategori = (c['kategori'] ?? 'Operasional Shelter').toString();
    final String deskripsi = (c['deskripsi'] ?? '').toString();
    final int target = (c['target_dana'] as int?) ?? 1;
    final int terkumpul = (c['dana_terkumpul'] as int?) ?? 0;
    final double progress =
        target > 0 ? (terkumpul / target).clamp(0.0, 1.0) : 0.0;
    final int persen = (progress * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Donasi'),
        backgroundColor: AppTheme.bgSoftBlueTop,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppTheme.navyPrimary),
          tooltip: 'Kembali ke Katalog Donasi',
          onPressed: () => Navigator.pop(context, false),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.badgeSoftBlue,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      kategori,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.tealActive,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    judul,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    deskripsi,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: AppTheme.bgSoftBlueTop,
                      color: AppTheme.orangeAction,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Terkumpul ${_formatRupiah(terkumpul)} ($persen%)',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navyPrimary,
                        ),
                      ),
                      Text(
                        'Target ${_formatRupiah(target)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Form Donasi',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Pilih Nominal Cepat',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _presetAmounts.map((amt) {
                      final current = int.tryParse(
                            _amountController.text
                                .replaceAll(RegExp(r'[^0-9]'), ''),
                          ) ??
                          0;
                      final active = current == amt;
                      return ChoiceChip(
                        label: Text(_formatRupiah(amt)),
                        selected: active,
                        onSelected: (_) {
                          setState(
                              () => _amountController.text = amt.toString());
                        },
                        selectedColor: AppTheme.navyPrimary,
                        backgroundColor: AppTheme.bgSoftBlueTop,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: active ? Colors.white : AppTheme.navyPrimary,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Nominal Donasi (Rp)',
                      filled: true,
                      fillColor: AppTheme.bgSoftBlueTop,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _donorNameController,
                    decoration: InputDecoration(
                      labelText: 'Nama Donatur (Opsional)',
                      hintText: 'Kosongkan untuk tampil sebagai Donatur Baik',
                      filled: true,
                      fillColor: AppTheme.bgSoftBlueTop,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Metode Pembayaran',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedPayment,
                    isExpanded: true,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppTheme.bgSoftBlueTop,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: _paymentMethods
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text(m, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedPayment = val);
                    },
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _messageController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Pesan Dukungan (Opsional)',
                      hintText: 'Semangat terus untuk anabul di Wonokromo',
                      filled: true,
                      fillColor: AppTheme.bgSoftBlueTop,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitDonation,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.orangeAction,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              widget.isGuest
                                  ? 'Masuk untuk Berdonasi'
                                  : 'Kirim Donasi Sekarang',
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
