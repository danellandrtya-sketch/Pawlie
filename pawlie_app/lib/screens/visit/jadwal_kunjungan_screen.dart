import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/api_config.dart';
import '../adoption/pengajuan_adopsi_screen.dart';

class JadwalKunjunganScreen extends StatefulWidget {
  final Map<String, dynamic>? initialPet;
  final List<Map<String, dynamic>> availablePets;
  final int? userId;
  final String? initialVisitType;

  const JadwalKunjunganScreen({
    super.key,
    this.initialPet,
    this.availablePets = const [],
    this.userId,
    this.initialVisitType,
  });

  @override
  State<JadwalKunjunganScreen> createState() => _JadwalKunjunganScreenState();
}

class _JadwalKunjunganScreenState extends State<JadwalKunjunganScreen> {
  static const Color _navy = Color(0xFF16294A);
  static const Color _orange = Color(0xFFF97316);
  static const Color _bgSoft = Color(0xFFF4F7FB);
  static const Color _borderSoft = Color(0xFFE3EAF4);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();

  final List<String> _visitTypes = [
    'Meet & Greet Hewan',
    'Survei Adopsi',
    'Kunjungan Shelter',
  ];

  final List<String> _timeSlots = [
    '09:00 - 10:30 WIB',
    '11:00 - 12:30 WIB',
    '13:30 - 15:00 WIB',
    '15:30 - 17:00 WIB',
  ];

  String _selectedType = 'Meet & Greet Hewan';
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  String _selectedSlot = '09:00 - 10:30 WIB';
  int _visitorCount = 1;
  String? _selectedPetName;
  bool _isSubmitting = false;

  final List<Map<String, dynamic>> _scheduledVisits = [];

  String get _apiBaseUrl => ApiConfig.baseUrl;

  @override
  void initState() {
    super.initState();
    if (_visitTypes.contains(widget.initialVisitType)) {
      _selectedType = widget.initialVisitType!;
    }
    final initName = widget.initialPet?['nama']?.toString().trim();
    if (initName != null && initName.isNotEmpty) {
      _selectedPetName = initName;
    } else if (widget.availablePets.isNotEmpty) {
      _selectedPetName = widget.availablePets.first['nama']?.toString();
    }
  }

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

  List<String> _petOptions() {
    final List<String> opts = [];
    if (widget.initialPet != null && widget.initialPet!['nama'] != null) {
      final n = widget.initialPet!['nama'].toString().trim();
      if (n.isNotEmpty) opts.add(n);
    }
    for (final p in widget.availablePets) {
      final n = (p['nama'] ?? '').toString().trim();
      if (n.isNotEmpty && !opts.contains(n)) {
        opts.add(n);
      }
    }
    return opts;
  }

  int _selectedPetId() {
    final initialId = widget.initialPet?['id'];
    if (widget.initialPet?['nama']?.toString() == _selectedPetName &&
        initialId != null) {
      return int.tryParse(initialId.toString()) ?? 0;
    }
    for (final pet in widget.availablePets) {
      if (pet['nama']?.toString() == _selectedPetName) {
        return int.tryParse(pet['id']?.toString() ?? '') ?? 0;
      }
    }
    return 0;
  }

  Future<void> _submitVisit() async {
    if (_isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);

    final petLabel = _selectedType == 'Kunjungan Shelter'
        ? 'Area Shelter Umum'
        : (_selectedPetName ?? 'Hewan Shelter');
    final dateLabel = _formatDateId(_selectedDate);
    const statusLabel = 'Menunggu Konfirmasi';
    final isAdoptionSurvey = _selectedType == 'Survei Adopsi';
    final petId = _selectedPetId();
    if (isAdoptionSurvey && (widget.userId == null || petId <= 0)) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Pilih hewan dari katalog untuk menjadwalkan survei adopsi.'),
        ),
      );
      return;
    }
    int? adoptionVisitId;

    try {
      final res = await http
          .post(
            Uri.parse('$_apiBaseUrl/simpan_kunjungan.php'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'jenis_kunjungan': _selectedType,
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
              'pet_id': petId,
            }),
          )
          .timeout(const Duration(seconds: 6));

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
      adoptionVisitId =
          int.tryParse(decoded['adoption_visit_id']?.toString() ?? '');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan jadwal kunjungan: $e')),
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _scheduledVisits.insert(0, {
        'pet': petLabel,
        'type': _selectedType,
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
            _SummaryRow(label: 'Jenis', value: _selectedType),
            _SummaryRow(label: 'Tujuan', value: petLabel),
            _SummaryRow(label: 'Tanggal', value: dateLabel),
            _SummaryRow(label: 'Jam', value: _selectedSlot),
            _SummaryRow(label: 'Pengunjung', value: '$_visitorCount orang'),
            const _SummaryRow(label: 'Status', value: statusLabel),
          ],
        ),
        actions: [
          if (isAdoptionSurvey)
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Nanti'),
            ),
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
              if (isAdoptionSurvey && adoptionVisitId != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PengajuanAdopsiScreen(
                      userId: widget.userId!,
                      visitId: adoptionVisitId,
                    ),
                  ),
                );
              }
            },
            child: Text(isAdoptionSurvey ? 'Lihat Proses Adopsi' : 'Selesai'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final petOptions = _petOptions();
    if (petOptions.isNotEmpty &&
        (_selectedPetName == null || !petOptions.contains(_selectedPetName))) {
      _selectedPetName = petOptions.first;
    }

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
            _SectionCard(
              title: '1. Jenis Kunjungan',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _visitTypes.map((type) {
                  final selected = _selectedType == type;
                  return ChoiceChip(
                    label: Text(type),
                    selected: selected,
                    selectedColor: _orange,
                    backgroundColor: _bgSoft,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : _navy,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: selected ? _orange : _borderSoft),
                    ),
                    onSelected: (_) => setState(() => _selectedType = type),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),
            if (_selectedType != 'Kunjungan Shelter') ...[
              _SectionCard(
                title: '2. Pilih Hewan Tujuan',
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedPetName,
                  decoration: _inputDecoration('Pilih hewan di shelter'),
                  items: petOptions
                      .map((name) =>
                          DropdownMenuItem(value: name, child: Text(name)))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedPetName = val),
                ),
              ),
              if (petOptions.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Belum ada data hewan tersedia. Muat ulang katalog sebelum menjadwalkan survei adopsi.',
                    style: TextStyle(color: Colors.redAccent, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 14),
            ],
            _SectionCard(
              title: _selectedType == 'Kunjungan Shelter'
                  ? '2. Tanggal & Sesi Jam'
                  : '3. Tanggal & Sesi Jam',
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
                        border: Border.all(color: _borderSoft),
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
                                  color: _navy,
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
        border: Border.all(color: const Color(0xFFE3EAF4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFF16294A),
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
              onTap != null ? const Color(0xFFF4F7FB) : const Color(0x0A000000),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE3EAF4)),
        ),
        child: Icon(
          icon,
          size: 18,
          color: onTap != null ? const Color(0xFF16294A) : Colors.black26,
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
              color: Color(0xFF16294A),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
