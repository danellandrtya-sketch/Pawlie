import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/api_config.dart';
import '../../core/app_theme.dart';
import '../auth/login_screen.dart';
import 'invoice_perawatan_screen.dart';
import '../../widgets/dummy_payment_checkout.dart';

class DetailPerawatanScreen extends StatefulWidget {
  final Map<String, dynamic> packageItem;
  final bool isGuest;
  final int? userId;

  const DetailPerawatanScreen({
    super.key,
    required this.packageItem,
    required this.isGuest,
    this.userId,
  });

  @override
  State<DetailPerawatanScreen> createState() => _DetailPerawatanScreenState();
}

class _DetailPerawatanScreenState extends State<DetailPerawatanScreen> {
  final TextEditingController _petNameController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  String _selectedTime = '10:00 WIB';
  String _selectedPayment = 'QRIS';
  bool _isSubmitting = false;

  final List<String> _timeSlots = [
    '09:00 WIB',
    '10:00 WIB',
    '13:00 WIB',
    '15:00 WIB',
  ];

  final List<String> _paymentMethods = [
    'QRIS',
    'Transfer Bank (BCA / Mandiri)',
    'Bayar Tunai di Shelter',
  ];

  @override
  void dispose() {
    _petNameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _formatRupiah(int amount) {
    final str = amount.toString();
    final reg = RegExp(r'\B(?=(\d{3})+(?!\d))');
    return 'Rp ${str.replaceAllMapped(reg, (m) => '.')}';
  }

  String _formatDateIso(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _formatDateLabel(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<Map<String, dynamic>?> _confirmPayment(int bookingId) async {
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/simpan_booking_perawatan.php'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'action': 'confirm_payment',
        'booking_id': bookingId,
      }),
    );
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200 || decoded['status'] != true) {
      throw Exception(
        (decoded['message'] ?? 'Pembayaran gagal dikonfirmasi').toString(),
      );
    }
    return decoded;
  }

  Future<void> _showPaymentSheet({
    required int bookingId,
    required String paketName,
    required String petName,
    required int harga,
  }) async {
    final paymentResult = await showDummyPaymentCheckout(
      context: context,
      reference: 'BOOK-$bookingId',
      paymentMethod: _selectedPayment,
      amount: harga,
      onCheckPayment: () => _confirmPayment(bookingId),
    );
    if (!mounted || paymentResult == null) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InvoicePerawatanScreen(
          invoiceData: {
            'invoice_number': paymentResult['invoice_number'],
            'nama_paket': paketName,
            'nama_hewan': petName,
            'tanggal_perawatan': _formatDateIso(_selectedDate),
            'sesi_jam': _selectedTime,
            'metode_pembayaran': _selectedPayment,
            'total_bayar': harga,
          },
        ),
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _submitBooking() async {
    if (widget.isGuest) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }

    final petName = _petNameController.text.trim();
    if (petName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nama hewan terlebih dahulu')),
      );
      return;
    }

    final item = widget.packageItem;
    final int paketId = int.tryParse('${item['id'] ?? 0}') ?? 0;
    final int harga = (item['harga'] as int?) ?? 0;

    setState(() => _isSubmitting = true);
    try {
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/simpan_booking_perawatan.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'paket_id': paketId,
          'nama_hewan': petName,
          'tanggal_perawatan': _formatDateIso(_selectedDate),
          'sesi_jam': _selectedTime,
          'catatan': _notesController.text.trim(),
          'metode_pembayaran': _selectedPayment,
          'total_bayar': harga,
          'user_id': widget.userId,
        }),
      );

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (res.statusCode == 200 && decoded['status'] == true) {
        final bookingId = int.tryParse('${decoded['id'] ?? 0}') ?? 0;
        await _showPaymentSheet(
          bookingId: bookingId,
          paketName: '${item['nama']}',
          petName: petName,
          harga: harga,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text((decoded['message'] ?? 'Gagal menyimpan booking')
                  .toString())),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error koneksi booking: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.packageItem;
    final String nama = (item['nama'] ?? '').toString();
    final String kategori = (item['kategori'] ?? '').toString();
    final String durasi = (item['durasi'] ?? '').toString();
    final String deskripsi = (item['deskripsi'] ?? '').toString();
    final int harga = (item['harga'] as int?) ?? 0;
    final List<String> rincian = (item['rincian'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Perawatan'),
        backgroundColor: AppTheme.bgSoftBlueTop,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppTheme.navyPrimary),
          tooltip: 'Kembali ke Katalog Perawatan',
          onPressed: () => Navigator.pop(context),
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
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.badgeSoftBlue,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'Khusus $kategori',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.tealActive,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        durasi,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    nama,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _formatRupiah(harga),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.orangeAction,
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
                  const SizedBox(height: 14),
                  const Text(
                    'Termasuk dalam Paket:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...rincian.map(
                    (step) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded,
                              size: 16, color: AppTheme.tealActive),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              step,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.navyPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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
                    'Detail Booking & Pembayaran',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _petNameController,
                    decoration: InputDecoration(
                      labelText: 'Nama Hewan Peliharaan',
                      hintText: 'Contoh: Mochi / Buddy',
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
                    'Pilih Tanggal Perawatan',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppTheme.bgSoftBlueTop,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded,
                              size: 18, color: AppTheme.navyPrimary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _formatDateLabel(_selectedDate),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.navyPrimary,
                              ),
                            ),
                          ),
                          const Text(
                            'Ubah',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.orangeAction,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Pilih Sesi Jam (Shelter Wonokromo)',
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
                    children: _timeSlots.map((slot) {
                      final active = _selectedTime == slot;
                      return ChoiceChip(
                        label: Text(slot),
                        selected: active,
                        onSelected: (_) => setState(() => _selectedTime = slot),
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
                    controller: _notesController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Catatan Kondisi Hewan (Opsional)',
                      hintText: 'Misal: sensitif pada bagian telinga',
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
                        .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedPayment = val);
                    },
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.bgSoftBlueTop,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Pembayaran',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.navyPrimary,
                          ),
                        ),
                        Text(
                          _formatRupiah(harga),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.orangeAction,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitBooking,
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
                                  ? 'Masuk untuk Booking & Bayar'
                                  : 'Konfirmasi Booking & Bayar',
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
