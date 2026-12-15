import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/api_config.dart';
import '../../core/app_theme.dart';
import 'detail_perawatan_screen.dart';

class PerawatanScreen extends StatefulWidget {
  final bool isGuest;
  final int? userId;
  final VoidCallback onBackToBeranda;

  const PerawatanScreen({
    super.key,
    required this.isGuest,
    this.userId,
    required this.onBackToBeranda,
  });

  @override
  State<PerawatanScreen> createState() => _PerawatanScreenState();
}

class _PerawatanScreenState extends State<PerawatanScreen> {
  final List<String> _categories = ['Semua', 'Anjing', 'Kucing'];
  String _selectedCategory = 'Semua';
  List<Map<String, dynamic>> _packages = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchPackages();
  }

  Future<void> _fetchPackages() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final res = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/get_paket_perawatan.php'));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        if (decoded['status'] == true && decoded['data'] is List) {
          final List<dynamic> raw = decoded['data'] as List<dynamic>;
          setState(() {
            _packages = raw.map((e) {
              final m = Map<String, dynamic>.from(e as Map);
              final kat = (m['kategori'] ?? 'Anjing').toString();
              final rincianList = (m['rincian'] is List)
                  ? (m['rincian'] as List).map((x) => x.toString()).toList()
                  : <String>[];
              return {
                'id': (m['id'] ?? '').toString(),
                'nama': (m['nama'] ?? '').toString(),
                'kategori': kat,
                'harga': int.tryParse('${m['harga'] ?? 0}') ?? 0,
                'durasi': (m['durasi'] ?? '60 Menit').toString(),
                'deskripsi': (m['deskripsi'] ?? '').toString(),
                'rincian': rincianList,
                'icon': kat.toLowerCase().contains('kucing')
                    ? Icons.cruelty_free_rounded
                    : Icons.pets_rounded,
              };
            }).toList();
            _isLoading = false;
          });
          return;
        }
      }
      setState(() {
        _errorMessage = 'Gagal memuat paket perawatan dari db_pawlie.';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Tidak dapat terhubung ke API perawatan: $e';
        _isLoading = false;
      });
    }
  }

  String _formatRupiah(int amount) {
    final str = amount.toString();
    final reg = RegExp(r'\B(?=(\d{3})+(?!\d))');
    return 'Rp ${str.replaceAllMapped(reg, (m) => '.')}';
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _selectedCategory == 'Semua'
        ? _packages
        : _packages
            .where((item) => item['kategori'] == _selectedCategory)
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perawatan Hewan'),
        backgroundColor: AppTheme.bgSoftBlueTop,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppTheme.navyPrimary),
          tooltip: 'Kembali ke Beranda',
          onPressed: widget.onBackToBeranda,
        ),
        actions: [
          IconButton(
            onPressed: _fetchPackages,
            icon: const Icon(Icons.refresh, color: AppTheme.navyPrimary),
            tooltip: 'Muat Ulang',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.navyPrimary,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                children: [
                  Icon(Icons.local_hospital_rounded,
                      color: AppTheme.orangeAction, size: 28),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Klinik & Grooming Pawlie',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Shelter Wonokromo, Surabaya • 09.00 - 17.00 WIB',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            height: 38,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = _categories[index];
                final active = _selectedCategory == cat;
                return ChoiceChip(
                  label: Text(cat),
                  selected: active,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                  selectedColor: AppTheme.orangeAction,
                  backgroundColor: AppTheme.surfaceWhite,
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : AppTheme.navyPrimary,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide.none,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_errorMessage!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _fetchPackages,
                                child: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          return InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DetailPerawatanScreen(
                                    packageItem: item,
                                    isGuest: widget.isGuest,
                                    userId: widget.userId,
                                  ),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(18),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceWhite,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 64,
                                    height: 64,
                                    decoration: BoxDecoration(
                                      color: AppTheme.badgeSoftBlue,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Icon(
                                      (item['icon'] as IconData?) ??
                                          Icons.pets_rounded,
                                      color: AppTheme.navyPrimary,
                                      size: 30,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3),
                                              decoration: BoxDecoration(
                                                color: AppTheme.badgeSoftBlue,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                item['kategori'].toString(),
                                                style: const TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppTheme.tealActive,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              item['durasi'].toString(),
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: AppTheme.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          item['nama'].toString(),
                                          style: const TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.navyPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _formatRupiah(
                                              (item['harga'] as int?) ?? 0),
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.orangeAction,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right_rounded,
                                      color: AppTheme.textMuted),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
