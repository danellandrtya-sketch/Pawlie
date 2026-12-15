import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../core/api_config.dart';
import '../../core/app_theme.dart';
import '../adoption/pengajuan_adopsi_screen.dart';

class AktivitasScreen extends StatefulWidget {
  final String type;
  final String title;
  final int? userId;

  const AktivitasScreen({
    super.key,
    required this.type,
    required this.title,
    this.userId,
  });

  @override
  State<AktivitasScreen> createState() => _AktivitasScreenState();
}

class _AktivitasScreenState extends State<AktivitasScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await http
          .get(
            Uri.parse(
                '${ApiConfig.baseUrl}/get_aktivitas.php?type=${widget.type}${widget.userId == null ? '' : '&user_id=${widget.userId}'}'),
          )
          .timeout(const Duration(seconds: 8));
      final decoded = jsonDecode(res.body);
      if (res.statusCode == 200 &&
          decoded is Map &&
          decoded['status'] == true) {
        _items = (decoded['data'] as List<dynamic>)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
      } else {
        _error = decoded is Map
            ? decoded['message']?.toString()
            : 'Gagal memuat aktivitas';
      }
    } catch (e) {
      _error = 'Tidak dapat terhubung ke server: $e';
    }

    if (!mounted) return;
    setState(() => _loading = false);
  }

  String _text(Map<String, dynamic> item, List<String> keys) {
    for (final key in keys) {
      final value = item[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }
    return '-';
  }

  String _rupiah(dynamic value) {
    final amount = int.tryParse(value?.toString() ?? '') ?? 0;
    final text = amount.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
        );
    return 'Rp $text';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgSoftBlueTop,
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: AppTheme.bgSoftBlueTop,
        foregroundColor: AppTheme.navyPrimary,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ListView(
                    children: [
                      const SizedBox(height: 100),
                      Center(
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppTheme.textMuted),
                        ),
                      ),
                    ],
                  )
                : _items.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 100),
                          Center(
                            child: Text(
                              'Belum ada aktivitas.',
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: _items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, index) {
                          final item = _items[index];
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: _buildItem(item),
                          );
                        },
                      ),
      ),
    );
  }

  Widget _buildItem(Map<String, dynamic> item) {
    if (widget.type == 'kunjungan') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_text(item, ['nama_hewan']),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
              '${_text(item, ['tanggal_kunjungan'])} • ${_text(item, [
                    'sesi_jam'
                  ])}',
              style: const TextStyle(fontSize: 12.5)),
          Text('Jenis: ${_text(item, ['jenis_kunjungan'])}',
              style: const TextStyle(fontSize: 12.5)),
          _status(item['status']),
          if (item['jenis_kunjungan'] == 'Survei Adopsi' &&
              item['status'] == 'Selesai Berkunjung' &&
              widget.userId != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PengajuanAdopsiScreen(
                      userId: widget.userId!,
                      initialPet: {
                        'id': item['hewan_id'],
                        'nama': _text(item, ['nama_hewan']),
                      },
                      visitId: int.tryParse(item['id']?.toString() ?? ''),
                    ),
                  ),
                ),
                icon: const Icon(Icons.favorite_border_rounded),
                label: const Text('Ajukan adopsi online'),
              ),
            ),
        ],
      );
    }
    if (widget.type == 'booking') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_text(item, ['nama_paket']),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('Hewan: ${_text(item, ['nama_hewan'])}',
              style: const TextStyle(fontSize: 12.5)),
          Text(
              '${_text(item, ['tanggal_perawatan'])} • ${_text(item, [
                    'sesi_jam'
                  ])}',
              style: const TextStyle(fontSize: 12.5)),
          Text(_rupiah(item['total_bayar']),
              style: const TextStyle(
                  fontWeight: FontWeight.w700, color: AppTheme.orangeAction)),
          Text(
            'Pembayaran: ${_text(item, ['status_pembayaran'])}',
            style: const TextStyle(fontSize: 12.5),
          ),
          _status(item['status']),
        ],
      );
    }
    if (widget.type == 'donasi') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_text(item, ['nama_kampanye']),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('Donatur: ${_text(item, ['nama_donatur'])}',
              style: const TextStyle(fontSize: 12.5)),
          Text(_rupiah(item['nominal']),
              style: const TextStyle(
                  fontWeight: FontWeight.w700, color: AppTheme.orangeAction)),
          Text('Pembayaran: ${_text(item, ['metode_pembayaran'])}',
              style: const TextStyle(fontSize: 12.5)),
          _status(item['status_pembayaran']),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Hewan: ${_text(item, ['nama_hewan'])}',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('Alasan: ${_text(item, ['alasan_adopsi'])}',
            style: const TextStyle(fontSize: 12.5)),
        Text('Pembayaran: ${_text(item, ['status_pembayaran'])}',
            style: const TextStyle(fontSize: 12.5)),
        if ((int.tryParse(item['ongkir']?.toString() ?? '') ?? 0) > 0)
          Text('Ongkir: ${_rupiah(item['ongkir'])}',
              style: const TextStyle(fontSize: 12.5)),
        if (_text(item, ['invoice_number']) != '-')
          Text('Invoice: ${_text(item, ['invoice_number'])}',
              style: const TextStyle(fontSize: 12.5)),
        if (_text(item, ['nomor_sertifikat']) != '-')
          Text('Sertifikat: ${_text(item, ['nomor_sertifikat'])}',
              style: const TextStyle(fontSize: 12.5)),
        _status(item['status']),
      ],
    );
  }

  Widget _status(dynamic status) {
    final label = status?.toString().isNotEmpty == true
        ? status.toString()
        : 'Menunggu Konfirmasi';
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.badgeSoftBlue,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: AppTheme.tealActive,
        ),
      ),
    );
  }
}
