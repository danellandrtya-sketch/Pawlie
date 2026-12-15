import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../core/api_config.dart';
import '../../core/app_theme.dart';
import '../../widgets/dummy_payment_checkout.dart';
import 'invoice_adopsi_screen.dart';

class PengajuanAdopsiScreen extends StatefulWidget {
  final int userId;
  final Map<String, dynamic>? initialPet;
  final int? visitId;

  const PengajuanAdopsiScreen({
    super.key,
    required this.userId,
    this.initialPet,
    this.visitId,
  });

  @override
  State<PengajuanAdopsiScreen> createState() => _PengajuanAdopsiScreenState();
}

class _PengajuanAdopsiScreenState extends State<PengajuanAdopsiScreen> {
  final _formKey = GlobalKey<FormState>();
  final _experienceController = TextEditingController();
  final _reasonController = TextEditingController();
  final _deliveryAddressController = TextEditingController();

  List<Map<String, dynamic>> _pets = [];
  List<Map<String, dynamic>> _applications = [];
  Map<String, dynamic>? _selectedPet;
  PlatformFile? _ktpFile;
  Uint8List? _ktpBytes;
  String _residence = 'Rumah sendiri';
  String? _handoverMethod;
  String _selectedPaymentMethod = 'QRIS';
  bool _acceptedHouseholdConsent = false;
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
    _deliveryAddressController.dispose();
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
          decoded['pets'] is! List ||
          decoded['applications'] is! List) {
        throw Exception(
          decoded is Map
              ? (decoded['message'] ?? 'Gagal memuat proses adopsi').toString()
              : 'Respons server tidak valid',
        );
      }

      final pets = (decoded['pets'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      final applications = (decoded['applications'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      if (!mounted) return;
      setState(() {
        _pets = pets;
        _applications = applications;
        _loading = false;
        if (_selectedPet != null) {
          final selectedPetId = _selectedPet!['id']?.toString();
          final index = pets
              .indexWhere((item) => item['id']?.toString() == selectedPetId);
          _selectedPet = index < 0 ? null : pets[index];
        } else if (widget.initialPet != null) {
          final initialPetId = widget.initialPet!['id']?.toString();
          final index =
              pets.indexWhere((item) => item['id']?.toString() == initialPetId);
          _selectedPet = index < 0 ? null : pets[index];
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
    final pet = _selectedPet;
    if (pet == null || _submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_ktpFile == null || _ktpBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih dokumen KTP sebelum melanjutkan.')),
      );
      return;
    }
    if (!_acceptedHouseholdConsent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pastikan penghuni rumah menyetujui adopsi ini.'),
        ),
      );
      return;
    }
    if (!_acceptedRequirements) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Setujui seluruh persyaratan sebelum melanjutkan.'),
        ),
      );
      return;
    }
    final handoverMethod = _handoverMethod;
    if (handoverMethod == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih metode serah terima.')),
      );
      return;
    }
    if (handoverMethod == 'Diantar ke Rumah' &&
        _deliveryAddressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alamat pengiriman wajib diisi.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final fields = <String, String>{
        'user_id': widget.userId.toString(),
        'hewan_id': pet['id'].toString(),
        'status_tempat_tinggal': _residence,
        'pengalaman_memelihara': _experienceController.text.trim(),
        'alasan_adopsi': _reasonController.text.trim(),
        'persetujuan_penghuni': 'true',
        'persyaratan_disetujui': 'true',
        'metode_serah_terima': handoverMethod,
        'alamat_pengantaran': handoverMethod == 'Diantar ke Rumah'
            ? _deliveryAddressController.text.trim()
            : '',
      };
      if (widget.visitId != null) {
        fields['visit_id'] = widget.visitId.toString();
      }
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/simpan_pengajuan_adopsi.php'),
      )
        ..fields.addAll(fields)
        ..files.add(
          http.MultipartFile.fromBytes(
            'ktp_file',
            _ktpBytes!,
            filename: _ktpFile!.name,
          ),
        );
      final streamedResponse =
          await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse);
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
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengirim pengajuan: $e')),
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _selectedPet = null;
      _ktpFile = null;
      _ktpBytes = null;
      _acceptedHouseholdConsent = false;
      _acceptedRequirements = false;
      _handoverMethod = null;
      _deliveryAddressController.clear();
      _experienceController.clear();
      _reasonController.clear();
      _submitting = false;
    });
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.check_circle_rounded,
          size: 52,
          color: AppTheme.tealActive,
        ),
        title: const Text('Berhasil diajukan'),
        content: Text(
          'Pengajuan adopsi ${pet['nama'] ?? 'hewan ini'} berhasil dikirim '
          'dan sedang menunggu tinjauan shelter.',
          textAlign: TextAlign.center,
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
    if (mounted) await _loadAdoptionData();
  }

  Future<void> _updatePendingHandover(
    Map<String, dynamic> application,
  ) async {
    final applicationId =
        int.tryParse(application['id']?.toString() ?? '') ?? 0;
    if (applicationId <= 0 || _submitting) return;

    final formKey = GlobalKey<FormState>();
    final addressController = TextEditingController(
      text: _status(application, 'alamat_pengantaran') == '-'
          ? ''
          : _status(application, 'alamat_pengantaran'),
    );
    final passwordController = TextEditingController();
    final currentMethod = _status(application, 'metode_serah_terima');
    String? method = currentMethod == 'Diantar ke Rumah' ||
            currentMethod == 'Ambil di Shelter'
        ? currentMethod
        : null;

    try {
      final preference = await showDialog<Map<String, String>>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: const Text('Pilihan serah terima'),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    key: ValueKey(method),
                    initialValue: method,
                    decoration: const InputDecoration(
                      labelText: 'Metode serah terima',
                    ),
                    hint: const Text('Pilih metode serah terima'),
                    items: const [
                      DropdownMenuItem(
                        value: 'Ambil di Shelter',
                        child: Text('Ambil di Shelter'),
                      ),
                      DropdownMenuItem(
                        value: 'Diantar ke Rumah',
                        child: Text('Diantar ke Rumah'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setDialogState(() {
                        method = value;
                        if (value == 'Ambil di Shelter') {
                          addressController.clear();
                        }
                      });
                    },
                    validator: (value) =>
                        value == null ? 'Pilih metode serah terima' : null,
                  ),
                  if (method == 'Diantar ke Rumah')
                    TextFormField(
                      controller: addressController,
                      maxLength: 500,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Alamat pengiriman',
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                              ? 'Alamat pengiriman wajib diisi'
                              : null,
                    ),
                  TextFormField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Kata sandi saat ini',
                    ),
                    validator: (value) => (value ?? '').isEmpty
                        ? 'Masukkan kata sandi untuk mengonfirmasi perubahan'
                        : null,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (!(formKey.currentState?.validate() ?? false)) return;
                  final selectedMethod = method;
                  if (selectedMethod == null) return;
                  Navigator.pop(dialogContext, {
                    'metode_serah_terima': selectedMethod,
                    'alamat_pengantaran': selectedMethod == 'Diantar ke Rumah'
                        ? addressController.text.trim()
                        : '',
                    'current_password': passwordController.text,
                  });
                },
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      );
      if (preference == null) return;

      setState(() => _submitting = true);
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/update_pengajuan_pengiriman.php'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'user_id': widget.userId,
              'application_id': applicationId,
              ...preference,
            }),
          )
          .timeout(const Duration(seconds: 10));
      final decoded = jsonDecode(response.body);
      if (response.statusCode != 200 ||
          decoded is! Map ||
          decoded['status'] != true) {
        throw Exception(
          decoded is Map
              ? (decoded['message'] ?? 'Pilihan serah terima gagal diperbarui')
                  .toString()
              : 'Respons server tidak valid',
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilihan serah terima diperbarui.')),
      );
      await _loadAdoptionData();
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui pilihan: $message')),
      );
    } finally {
      addressController.dispose();
      passwordController.dispose();
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _pickKtpFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
      );
      if (files.isEmpty) return;

      final file = files.single;
      final fileSize = await file.length();
      if (fileSize == null || fileSize <= 0) {
        throw const FormatException('Ukuran dokumen KTP tidak dapat dibaca.');
      }
      if (fileSize > 5 * 1024 * 1024) {
        throw const FormatException('Ukuran dokumen KTP maksimal 5 MB.');
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        throw const FormatException('Berkas KTP kosong.');
      }
      if (bytes.length > 5 * 1024 * 1024) {
        throw const FormatException('Ukuran dokumen KTP maksimal 5 MB.');
      }
      if (!mounted) return;
      setState(() {
        _ktpFile = file;
        _ktpBytes = bytes;
      });
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('FormatException: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih dokumen KTP: $message')),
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

  Widget _buildPetCard(Map<String, dynamic> pet) {
    final isSelected = _selectedPet?['id']?.toString() == pet['id'].toString();
    final hasActiveApplication = pet['sudah_ada_pengajuan'] == true;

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
            _status(pet, 'nama'),
            style: const TextStyle(
              color: AppTheme.navyPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _status(pet, 'kategori'),
            style: const TextStyle(fontSize: 12.5),
          ),
          const SizedBox(height: 10),
          if (hasActiveApplication)
            const Text(
              'Pengajuanmu untuk hewan ini masih diproses.',
              style: TextStyle(
                color: AppTheme.textMuted,
                fontSize: 12,
              ),
            )
          else
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _selectedPet = pet;
                  _ktpFile = null;
                  _ktpBytes = null;
                  _handoverMethod = null;
                  _deliveryAddressController.clear();
                  _acceptedHouseholdConsent = false;
                  _acceptedRequirements = false;
                });
              },
              icon: Icon(isSelected ? Icons.check_circle : Icons.pets_rounded),
              label:
                  Text(isSelected ? 'Hewan dipilih' : 'Ajukan adopsi online'),
            ),
        ],
      ),
    );
  }

  Widget _buildApplicationCard(Map<String, dynamic> application) {
    final status = _status(application, 'status');
    final paymentStatus = _status(application, 'status_pembayaran');
    final handoverMethod = _status(application, 'metode_serah_terima');
    final deliveryAddress = _status(application, 'alamat_pengantaran');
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
          Text(
            handoverMethod == '-'
                ? 'Pilihan serah terima belum diisi'
                : 'Pilihan serah terima: $handoverMethod',
          ),
          if (deliveryAddress != '-')
            Text(
              'Alamat pengiriman: $deliveryAddress',
              style: const TextStyle(fontSize: 12),
            ),
          if (status == 'Menunggu Tinjauan')
            TextButton.icon(
              onPressed: _submitting
                  ? null
                  : () => _updatePendingHandover(application),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(
                handoverMethod == '-'
                    ? 'Lengkapi pilihan serah terima'
                    : 'Ubah pilihan serah terima',
              ),
            ),
          if (isApproved) ...[
            const SizedBox(height: 4),
            Text(
              amount > 0
                  ? 'Ongkir: ${_rupiah(amount)}'
                  : handoverMethod == 'Diantar ke Rumah'
                      ? 'Ongkir tidak dikenakan'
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
    final pet = _selectedPet!;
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
                'Formulir Adopsi Online',
                subtitle:
                    'Kunjungan shelter tidak wajib. Admin akan meninjau pengajuan dan dokumenmu.',
              ),
              Text(
                'Hewan: ${_status(pet, 'nama')}',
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
                maxLength: 1000,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Pengalaman dan hewan lain di rumah',
                  hintText:
                      'Ceritakan pengalaman memelihara serta hewan yang tinggal di rumah',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Ceritakan pengalaman dan hewan lain di rumah'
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
              DropdownButtonFormField<String>(
                key: ValueKey(_handoverMethod),
                initialValue: _handoverMethod,
                decoration: const InputDecoration(
                  labelText: 'Metode serah terima',
                  border: OutlineInputBorder(),
                ),
                hint: const Text('Pilih metode serah terima'),
                items: const [
                  DropdownMenuItem(
                    value: 'Ambil di Shelter',
                    child: Text('Ambil di Shelter'),
                  ),
                  DropdownMenuItem(
                    value: 'Diantar ke Rumah',
                    child: Text('Diantar ke Rumah'),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _handoverMethod = value;
                    if (value == 'Ambil di Shelter') {
                      _deliveryAddressController.clear();
                    }
                  });
                },
                validator: (value) =>
                    value == null ? 'Pilih metode serah terima' : null,
              ),
              if (_handoverMethod == 'Diantar ke Rumah') ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _deliveryAddressController,
                  maxLength: 500,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Alamat pengiriman',
                    hintText: 'Masukkan alamat lengkap untuk pengantaran',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Alamat pengiriman wajib diisi'
                      : null,
                ),
              ] else if (_handoverMethod == 'Ambil di Shelter') ...[
                const SizedBox(height: 8),
                const Text(
                  'Kamu mengambil hewan langsung di shelter; tidak ada ongkir.',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                  ),
                ),
              ] else ...[
                const SizedBox(height: 8),
                const Text(
                  'Pilih metode serah terima untuk melanjutkan.',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              const Text(
                'Shelter akan menentukan ongkir (jika diantar) dan menjadwalkan tanggal serta waktu serah terima setelah pengajuan ditinjau.',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _submitting ? null : _pickKtpFile,
                icon: const Icon(Icons.upload_file_rounded),
                label: Text(
                  _ktpFile == null
                      ? 'Unggah KTP (JPG, PNG, atau PDF)'
                      : 'Ganti KTP',
                ),
              ),
              if (_ktpFile != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${_ktpFile!.name} • ${((_ktpBytes?.length ?? 0) / (1024 * 1024)).toStringAsFixed(2)} MB',
                    style: const TextStyle(
                      color: AppTheme.tealActive,
                      fontSize: 12,
                    ),
                  ),
                ),
              const Text(
                'Dokumen KTP maksimal 5 MB. File disimpan privat dan hanya dapat dibuka admin yang berwenang.',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Pastikan tempat tinggal mengizinkan hewan dan seluruh penghuni '
                'setuju. Adopter bertanggung jawab menyediakan tempat aman, '
                'makanan, perawatan kesehatan, serta tidak menelantarkan atau '
                'memperjualbelikan hewan.',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _acceptedHouseholdConsent,
                onChanged: (value) => setState(
                  () => _acceptedHouseholdConsent = value ?? false,
                ),
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'Saya sudah mendapat izin pemilik tempat tinggal dan persetujuan penghuni rumah.',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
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
                    _submitting ? 'Mengirim...' : 'Kirim pengajuan online',
                  ),
                ),
              ),
              TextButton(
                onPressed: _submitting
                    ? null
                    : () => setState(() {
                          _selectedPet = null;
                          _ktpFile = null;
                          _ktpBytes = null;
                          _acceptedHouseholdConsent = false;
                          _acceptedRequirements = false;
                        }),
                child: const Text('Pilih hewan lain'),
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
                              '1. Pilih hewan dan kirim formulir adopsi online beserta KTP.\n'
                              '2. Admin meninjau persyaratan dan memberi keputusan.\n'
                              '3. Pilih diantar atau ambil di shelter; alamat diisi jika diantar.\n'
                              '4. Admin meninjau pengajuan, mengonfirmasi ongkir, dan mengatur jadwal serah terima.\n'
                              '5. Setelah serah terima, sertifikat adopsi tersedia di sini.\n'
                              'Kunjungan shelter untuk melihat hewan bersifat opsional.',
                              style: TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 12.5,
                                height: 1.5,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Tidak ada biaya adopsi tetap. Yang dibayar hanya '
                              'ongkir jika memilih diantar. QRIS di '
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
                        'Hewan tersedia untuk adopsi online',
                        subtitle:
                            'Pilih hewan untuk mengisi persyaratan adopsi.',
                      ),
                      if (_pets.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            'Saat ini belum ada hewan yang tersedia untuk diajukan.',
                            style: TextStyle(color: AppTheme.textMuted),
                          ),
                        )
                      else
                        ..._pets.map(_buildPetCard),
                      if (_selectedPet != null) ...[
                        const SizedBox(height: 10),
                        _buildRequirementsForm(),
                      ],
                      if (_applications.isEmpty && _pets.isEmpty)
                        const SizedBox(height: 6),
                    ],
                  ),
                ),
    );
  }
}
