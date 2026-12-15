import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../core/api_config.dart';
import '../../core/app_theme.dart';
import '../../widgets/dummy_payment_checkout.dart';
import 'invoice_adopsi_screen.dart';

class PengajuanAdopsiScreen extends StatefulWidget {
  final int userId;
  final int? visitId;

  const PengajuanAdopsiScreen({
    super.key,
    required this.userId,
    this.visitId,
  });

  @override
  State<PengajuanAdopsiScreen> createState() => _PengajuanAdopsiScreenState();
}

class _PengajuanAdopsiScreenState extends State<PengajuanAdopsiScreen> {
  final _formKey = GlobalKey<FormState>();
  final _experienceController = TextEditingController();
  final _reasonController = TextEditingController();

  List<Map<String, dynamic>> _surveys = [];
  List<Map<String, dynamic>> _applications = [];
  Map<String, dynamic>? _selectedSurvey;
  String _residence = 'Rumah sendiri';
  String _selectedPaymentMethod = 'QRIS';
  bool _acceptedRequirements = false;
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAdoptionData();
  }

  @override
  void dispose() {
    _experienceController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _loadAdoptionData() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final response = await http
          .get(
            Uri.parse(
              '${ApiConfig.baseUrl}/get_pengajuan_adopsi.php?user_id=${widget.userId}',
            ),
          )
          .timeout(const Duration(seconds: 8));
      final decoded = jsonDecode(response.body);
      if (response.statusCode != 200 ||
          decoded is! Map ||
          decoded['status'] != true ||
          decoded['surveys'] is! List ||
          decoded['applications'] is! List) {
        throw Exception(
          decoded is Map
              ? (decoded['message'] ?? 'Gagal memuat proses adopsi').toString()
              : 'Respons server tidak valid',
        );
      }

      final surveys = (decoded['surveys'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      final applications = (decoded['applications'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      if (!mounted) return;
      setState(() {
        _surveys = surveys;
        _applications = applications;
        _loading = false;
        if (_selectedSurvey != null) {
          final selectedVisitId = _selectedSurvey!['visit_id']?.toString();
          final index = surveys.indexWhere(
            (item) => item['visit_id']?.toString() == selectedVisitId,
          );
          _selectedSurvey = index < 0 ? null : surveys[index];
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Tidak dapat memuat proses adopsi: $e';
      });
    }
  }

  Future<void> _submitApplication() async {
    final survey = _selectedSurvey;
    if (survey == null || _submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_acceptedRequirements) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Setujui seluruh persyaratan sebelum melanjutkan.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/simpan_pengajuan_adopsi.php'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'user_id': widget.userId,
              'visit_id': survey['visit_id'],
              'hewan_id': survey['hewan_id'],
              'status_tempat_tinggal': _residence,
              'pengalaman_memelihara': _experienceController.text.trim(),
              'alasan_adopsi': _reasonController.text.trim(),
              'persyaratan_disetujui': _acceptedRequirements,
            }),
          )
          .timeout(const Duration(seconds: 8));
      final decoded = jsonDecode(response.body);
      if (response.statusCode != 200 ||
          decoded is! Map ||
          decoded['status'] != true) {
        throw Exception(
          decoded is Map
              ? (decoded['message'] ?? 'Pengajuan adopsi gagal dikirim')
                  .toString()
              : 'Respons server tidak valid',
        );
      }

      if (!mounted) return;
      setState(() {
        _selectedSurvey = null;
        _acceptedRequirements = false;
        _experienceController.clear();
        _reasonController.clear();
        _submitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pengajuan terkirim dan menunggu tinjauan shelter.'),
        ),
      );
      await _loadAdoptionData();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengirim pengajuan: $e')),
      );
    }
  }

  Future<Map<String, dynamic>?> _confirmPayment(
    Map<String, dynamic> application,
    String method,
  ) async {
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/konfirmasi_bayar_adopsi.php'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'user_id': widget.userId,
            'pengajuan_id': application['id'],
            'metode_pembayaran': method,
          }),
        )
        .timeout(const Duration(seconds: 8));
    final decoded = jsonDecode(response.body);
    if (response.statusCode != 200 ||
        decoded is! Map ||
        decoded['status'] != true) {
      throw Exception(
        decoded is Map
            ? (decoded['message'] ?? 'Pembayaran adopsi gagal').toString()
            : 'Respons server tidak valid',
      );
    }
    return Map<String, dynamic>.from(decoded);
  }

  Future<void> _payShipping(Map<String, dynamic> application) async {
    final paymentMethod = _selectedPaymentMethod;
    final amount = int.tryParse(application['ongkir']?.toString() ?? '') ?? 0;
    final id = application['id']?.toString() ?? '';
    final paymentResult = await showDummyPaymentCheckout(
      context: context,
      reference: 'ADP-$id',
      paymentMethod: paymentMethod,
      amount: amount,
      onCheckPayment: () => _confirmPayment(application, paymentMethod),
    );
    if (!mounted || paymentResult == null) return;

    final updatedApplication = <String, dynamic>{
      ...application,
      'status_pembayaran': 'Lunas',
      'invoice_number': paymentResult['invoice_number'],
      'metode_pembayaran_adopsi': paymentResult['metode_pembayaran'],
    };
    await _loadAdoptionData();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InvoiceAdopsiScreen(application: updatedApplication),
      ),
    );
  }

  Future<void> _showInvoice(Map<String, dynamic> application) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InvoiceAdopsiScreen(application: application),
      ),
    );
  }

  Future<void> _showCertificate(Map<String, dynamic> application) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SertifikatAdopsiScreen(application: application),
      ),
    );
  }

  String _status(Map<String, dynamic> data, String key) {
    final value = data[key]?.toString().trim() ?? '';
    return value.isEmpty ? '-' : value;
  }

  String _rupiah(dynamic raw) {
    final amount = int.tryParse(raw?.toString() ?? '') ?? 0;
    return 'Rp ${amount.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
        )}';
  }

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppTheme.navyPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSurveyCard(Map<String, dynamic> survey) {
    final isEligible = survey['dapat_mengajukan'] == true;
    final isSelected = _selectedSurvey?['visit_id']?.toString() ==
        survey['visit_id'].toString();
    final status = _status(survey, 'status_survei');
    final petAvailable = survey['status_hewan'] == 'Tersedia';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? AppTheme.orangeAction : const Color(0xFFE3EAF4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _status(survey, 'nama_hewan'),
            style: const TextStyle(
              color: AppTheme.navyPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${_status(survey, 'tanggal_kunjungan')} • ${_status(survey, 'sesi_jam')}',
            style: const TextStyle(fontSize: 12.5),
          ),
          const SizedBox(height: 6),
          Text(
            'Status survei: $status',
            style: const TextStyle(
              color: AppTheme.tealActive,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 10),
          if (isEligible)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _selectedSurvey = survey;
                        _acceptedRequirements = false;
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.orangeAction,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Saya mau mengadopsi'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () {
                    if (widget.visitId != null) {
                      Navigator.pop(context);
                    } else {
                      setState(() => _selectedSurvey = null);
                    }
                  },
                  child: const Text('Belum dulu'),
                ),
              ],
            )
          else
            Text(
              !petAvailable
                  ? 'Hewan ini sudah tidak tersedia.'
                  : survey['sudah_ada_pengajuan'] == true
                      ? 'Pengajuan untuk survei ini sudah dikirim.'
                      : status != 'Selesai Berkunjung'
                          ? 'Tunggu shelter menyelesaikan survei kunjungan.'
                          : 'Pengajuan belum dapat dibuat. Hubungi shelter untuk detailnya.',
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildApplicationCard(Map<String, dynamic> application) {
    final status = _status(application, 'status');
    final paymentStatus = _status(application, 'status_pembayaran');
    final amount = int.tryParse(application['ongkir']?.toString() ?? '') ?? 0;
    final isApproved = status == 'Disetujui' || status == 'Selesai';
    final isPaid = paymentStatus == 'Lunas';
    final hasCertificate =
        (application['nomor_sertifikat']?.toString() ?? '').isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE3EAF4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _status(application, 'nama_hewan'),
            style: const TextStyle(
              color: AppTheme.navyPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text('Pengajuan: $status'),
          Text('Pembayaran: $paymentStatus'),
          if (isApproved) ...[
            const SizedBox(height: 4),
            Text(
              amount > 0
                  ? 'Ongkir: ${_rupiah(amount)}'
                  : 'Tanpa biaya adopsi/ongkir (ambil di shelter)',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (_status(application, 'tanggal_serah_terima') != '-')
              Text(
                'Serah terima: ${_status(application, 'tanggal_serah_terima')} • '
                '${_status(application, 'sesi_serah_terima')}',
                style: const TextStyle(fontSize: 12),
              ),
          ],
          if (_status(application, 'catatan_admin') != '-')
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Catatan shelter: ${application['catatan_admin']}'),
            ),
          const SizedBox(height: 10),
          if (isApproved && amount > 0 && !isPaid) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: ['QRIS', 'Transfer'].map((method) {
                return ChoiceChip(
                  label: Text(method),
                  selected: _selectedPaymentMethod == method,
                  onSelected: (_) {
                    setState(() => _selectedPaymentMethod = method);
                  },
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (isApproved && amount > 0 && !isPaid)
                ElevatedButton.icon(
                  onPressed: () => _payShipping(application),
                  icon: const Icon(Icons.qr_code_2_rounded),
                  label: Text('Bayar ongkir ${_rupiah(amount)}'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.orangeAction,
                    foregroundColor: Colors.white,
                  ),
                ),
              if (isPaid)
                OutlinedButton.icon(
                  onPressed: () => _showInvoice(application),
                  icon: const Icon(Icons.receipt_long_rounded),
                  label: const Text('Lihat invoice'),
                ),
              if (status == 'Selesai' && hasCertificate)
                OutlinedButton.icon(
                  onPressed: () => _showCertificate(application),
                  icon: const Icon(Icons.workspace_premium_rounded),
                  label: const Text('Sertifikat adopsi'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRequirementsForm() {
    final survey = _selectedSurvey!;
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE3EAF4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle(
                'Persyaratan & Data Pemohon',
                subtitle: 'Pengajuan akan ditinjau admin setelah dikirim.',
              ),
              Text(
                'Hewan: ${_status(survey, 'nama_hewan')}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _residence,
                decoration: const InputDecoration(
                  labelText: 'Kondisi tempat tinggal',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Rumah sendiri',
                    child: Text('Rumah sendiri'),
                  ),
                  DropdownMenuItem(
                    value: 'Rumah keluarga',
                    child: Text('Rumah keluarga'),
                  ),
                  DropdownMenuItem(
                    value: 'Kontrak/kos dengan izin pemilik',
                    child: Text('Kontrak/kos dengan izin pemilik'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _residence = value);
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _experienceController,
                maxLength: 100,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Pengalaman merawat hewan',
                  hintText: 'Ceritakan pengalaman atau rencana perawatan',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Jelaskan pengalaman atau rencana perawatan'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _reasonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Alasan ingin mengadopsi',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Alasan adopsi wajib diisi'
                    : null,
              ),
              const SizedBox(height: 10),
              const Text(
                'Sebelum mengirim, pastikan kamu siap memenuhi kebutuhan makan '
                'dan kesehatan hewan, mendapat persetujuan penghuni rumah/pemilik '
                'kontrakan, menyediakan tempat yang aman, serta berkomitmen '
                'merawatnya dan tidak menelantarkan atau memperjualbelikannya.',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _acceptedRequirements,
                onChanged: (value) => setState(
                  () => _acceptedRequirements = value ?? false,
                ),
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'Saya memahami dan menyetujui persyaratan adopsi.',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submitApplication,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.orangeAction,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: Text(
                    _submitting ? 'Mengirim...' : 'Kirim pengajuan adopsi',
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _selectedSurvey = null),
                child: const Text('Belum dulu'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgSoftBlueTop,
      appBar: AppBar(
        title: const Text('Proses Adopsi'),
        backgroundColor: AppTheme.bgSoftBlueTop,
        foregroundColor: AppTheme.navyPrimary,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loading ? null : _loadAdoptionData,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat ulang status',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _loadAdoptionData,
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadAdoptionData,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Langkah adopsi',
                              style: TextStyle(
                                color: AppTheme.navyPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              '1. Jadwalkan dan selesaikan survei di shelter.\n'
                              '2. Isi persyaratan dan kirim pengajuan.\n'
                              '3. Tunggu tinjauan serta keputusan admin.\n'
                              '4. Jika disetujui, selesaikan ongkir (jika diantar), '
                              'lalu tunggu serah terima dan sertifikat.',
                              style: TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 12.5,
                                height: 1.5,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Tidak ada biaya adopsi tetap. Yang dibayar hanya '
                              'ongkir jika admin mengatur pengantaran. QRIS di '
                              'aplikasi masih simulasi.',
                              style: TextStyle(
                                color: AppTheme.orangeAction,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_applications.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        _sectionTitle('Pengajuan saya'),
                        ..._applications.map(_buildApplicationCard),
                      ],
                      const SizedBox(height: 18),
                      _sectionTitle(
                        'Survei adopsi saya',
                        subtitle:
                            'Pengajuan hanya dapat dikirim setelah admin menandai survei selesai.',
                      ),
                      if (_surveys.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            'Belum ada survei adopsi. Buka detail hewan, lalu pilih “Jadwalkan Survei Adopsi”.',
                            style: TextStyle(color: AppTheme.textMuted),
                          ),
                        )
                      else
                        ..._surveys.map(_buildSurveyCard),
                      if (_selectedSurvey != null) ...[
                        const SizedBox(height: 10),
                        _buildRequirementsForm(),
                      ],
                      if (_applications.isEmpty && _surveys.isEmpty)
                        const SizedBox(height: 6),
                    ],
                  ),
                ),
    );
  }
}
