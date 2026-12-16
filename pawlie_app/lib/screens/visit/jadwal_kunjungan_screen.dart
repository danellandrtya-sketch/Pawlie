import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/api_config.dart';
import '../../core/app_theme.dart';

class JadwalKunjunganScreen extends StatefulWidget {
  final int? userId;

  const JadwalKunjunganScreen({
    super.key,
    this.userId,
  });

  @override
  State<JadwalKunjunganScreen> createState() => _JadwalKunjunganScreenState();
}

class _JadwalKunjunganScreenState extends State<JadwalKunjunganScreen> {
  static const Color _navy = AppTheme.navyPrimary;
  static const Color _orange = AppTheme.orangeAction;
  static const Color _bgSoft = AppTheme.bgSoftBlueTop;
  static const Color _borderSoft = AppTheme.borderSoft;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();

  final List<String> _timeSlots = [
    '09:00 - 10:30 WIB',
    '11:00 - 12:30 WIB',
    '13:30 - 15:00 WIB',
    '15:30 - 17:00 WIB',
  ];

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  String _selectedSlot = '09:00 - 10:30 WIB';
  int _visitorCount = 1;
  bool _isSubmitting = false;

  final List<Map<String, dynamic>> _scheduledVisits = [];

  String get _apiBaseUrl => ApiConfig.baseUrl;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _formatDateId(DateTime d) {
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
    return '${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]} ${d.year}';
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(now)
          ? now.add(const Duration(days: 1))
          : _selectedDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
      helpText: 'Pilih Tanggal Kunjungan Shelter',
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _submitVisit() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);

    const visitType = 'Kunjungan Shelter';
    const petLabel = 'Area Shelter Umum';
    final dateLabel = _formatDateId(_selectedDate);
    const statusLabel = 'Menunggu Konfirmasi';

    try {
      final res = await http
          .post(
            Uri.parse('$_apiBaseUrl/simpan_kunjungan.php'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'jenis_kunjungan': visitType,
              'nama_hewan': petLabel,
              'tanggal_kunjungan': dateLabel,
              'tanggal_kunjungan_iso':
                  '${_selectedDate.year.toString().padLeft(4, '0')}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
              'sesi_jam': _selectedSlot,
              'jumlah_pengunjung': _visitorCount,
              'nama_pengunjung': _nameController.text.trim(),
              'no_hp': _phoneController.text.trim(),
              'catatan': _notesController.text.trim(),
              'user_id': widget.userId,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = jsonDecode(res.body);
      if (decoded is! Map ||
          res.statusCode != 200 ||
          decoded['status'] != true) {
        throw Exception(
          decoded is Map
              ? (decoded['message'] ?? 'Gagal menyimpan jadwal').toString()
              : 'Respons server tidak valid',
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      final message = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan jadwal kunjungan: $message')),
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _scheduledVisits.insert(0, {
        'pet': petLabel,
        'type': visitType,
        'date': dateLabel,
        'slot': _selectedSlot,
        'status': statusLabel,
      });
    });

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Jadwal Kunjungan Tercatat',
          style: TextStyle(fontWeight: FontWeight.w700, color: _navy),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Shelter Pawlie Wonokromo, Surabaya',
              style: TextStyle(fontSize: 12.5, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            const _SummaryRow(label: 'Jenis', value: 'Kunjungan Shelter'),
            const _SummaryRow(label: 'Tujuan', value: petLabel),
            _SummaryRow(label: 'Tanggal', value: dateLabel),
            _SummaryRow(label: 'Jam', value: _selectedSlot),
            _SummaryRow(label: 'Pengunjung', value: '$_visitorCount orang'),
            const _SummaryRow(label: 'Status', value: statusLabel),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _orange,
              foregroundColor: Colors.white,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
            },
            child: const Text('Selesai'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgSoft,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _navy,
        elevation: 0.5,
        title: const Text(
          'Jadwal Kunjungan',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            const _ShelterBannerCard(navy: _navy, orange: _orange),
            const SizedBox(height: 16),
            const _SectionCard(
              title: 'Kunjungan Shelter',
              child: Text(
                'Jadwalkan kunjungan untuk melihat hewan dan fasilitas shelter secara langsung.',
                style: TextStyle(
                  color: _navy,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: 'Tanggal & Sesi Jam',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 13),
                      decoration: BoxDecoration(
                        color: _bgSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.borderSoft),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.calendar_month_rounded,
                                  color: _navy, size: 20),
                              const SizedBox(width: 10),
                              Text(
                                _formatDateId(_selectedDate),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.navyPrimary,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const Text(
                            'Ubah',
                            style: TextStyle(
                              color: _orange,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Sesi Kunjungan',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.black54),
                  ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 3.1,
                    ),
                    itemCount: _timeSlots.length,
                    itemBuilder: (_, idx) {
                      final slot = _timeSlots[idx];
                      final isSelected = _selectedSlot == slot;
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _selectedSlot = slot),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected ? _navy : _bgSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: isSelected ? _navy : _borderSoft),
                          ),
                          child: Text(
                            slot,
                            style: TextStyle(
                              color: isSelected ? Colors.white : _navy,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: 'Data Pengunjung',
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Jumlah Pengunjung',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: _navy,
                            fontSize: 13.5),
                      ),
                      Row(
                        children: [
                          _CounterBtn(
                            icon: Icons.remove,
                            onTap: _visitorCount > 1
                                ? () => setState(() => _visitorCount--)
                                : null,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Text(
                              '$_visitorCount',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: _navy,
                              ),
                            ),
                          ),
                          _CounterBtn(
                            icon: Icons.add,
                            onTap: _visitorCount < 6
                                ? () => setState(() => _visitorCount++)
                                : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nameController,
                    decoration: _inputDecoration('Nama Lengkap'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama pengunjung wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: _inputDecoration('Nomor WhatsApp / HP'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nomor kontak wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 2,
                    decoration: _inputDecoration('Catatan tambahan (opsional)'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _orange,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: _isSubmitting ? null : _submitVisit,
                child: Text(
                  _isSubmitting
                      ? 'Menyimpan...'
                      : 'Konfirmasi Jadwal Kunjungan',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ),
            const SizedBox(height: 20),
            _SectionCard(
              title: 'Jadwal Kunjungan Saya',
              child: Column(
                children: _scheduledVisits.map((item) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _bgSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _borderSoft),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.pets_rounded,
                              color: _orange, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item['pet']} • ${item['type']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _navy,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${item['date']} • ${item['slot']}',
                                style: const TextStyle(
                                    color: Colors.black54, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: _borderSoft),
                          ),
                          child: Text(
                            item['status'] ?? 'Terjadwal',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _navy,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.black45, fontSize: 13.5),
      filled: true,
      fillColor: _bgSoft,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _borderSoft),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _navy, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.4),
      ),
    );
  }
}

class _ShelterBannerCard extends StatelessWidget {
  final Color navy;
  final Color orange;

  const _ShelterBannerCard({required this.navy, required this.orange});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: navy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: orange.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.location_on_rounded, color: orange, size: 26),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Shelter Pawlie • Wonokromo, Surabaya',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Buka Selasa–Minggu • 09:00–17:00 WIB',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppTheme.navyPrimary,
              fontSize: 14.5,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _CounterBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _CounterBtn({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color:
              onTap != null ? AppTheme.bgSoftBlueTop : const Color(0x0A000000),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.borderSoft),
        ),
        child: Icon(
          icon,
          size: 18,
          color: onTap != null ? AppTheme.navyPrimary : Colors.black26,
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.black54, fontSize: 13)),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppTheme.navyPrimary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
