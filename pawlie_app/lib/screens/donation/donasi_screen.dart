import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/api_config.dart';
import '../../core/app_theme.dart';
import 'detail_donasi_screen.dart';

class DonasiScreen extends StatefulWidget {
  final bool isGuest;
  final int? userId;
  final VoidCallback onBackToBeranda;

  const DonasiScreen({
    super.key,
    required this.isGuest,
    this.userId,
    required this.onBackToBeranda,
  });

  @override
  State<DonasiScreen> createState() => _DonasiScreenState();
}

class _DonasiScreenState extends State<DonasiScreen> {
  List<Map<String, dynamic>> _campaigns = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchCampaigns();
  }

  Future<void> _fetchCampaigns() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final res = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/get_kampanye_donasi.php'));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        if (decoded['status'] == true && decoded['data'] is List) {
          final List<dynamic> raw = decoded['data'] as List<dynamic>;
          setState(() {
            _campaigns = raw.map((e) {
              final m = Map<String, dynamic>.from(e as Map);
              return {
                'id': (m['id'] ?? '').toString(),
                'judul': (m['judul'] ?? '').toString(),
                'kategori': (m['kategori'] ?? 'Operasional Shelter').toString(),
                'target_dana': int.tryParse('${m['target_dana'] ?? 1}') ?? 1,
                'dana_terkumpul':
                    int.tryParse('${m['dana_terkumpul'] ?? 0}') ?? 0,
                'deskripsi': (m['deskripsi'] ?? '').toString(),
                'status': (m['status'] ?? 'Aktif').toString(),
              };
            }).toList();
            _isLoading = false;
          });
          return;
        }
      }
      setState(() {
        _errorMessage = 'Gagal memuat kampanye donasi dari db_pawlie.';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Tidak dapat terhubung ke API donasi: $e';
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Donasi Shelter'),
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
            onPressed: _fetchCampaigns,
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
                  Icon(Icons.volunteer_activism_rounded,
                      color: AppTheme.orangeAction, size: 28),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bantu Anabul Shelter Wonokromo',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Surabaya • Pakan, vaksinasi, dan perawatan harian',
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
                                onPressed: _fetchCampaigns,
                                child: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _fetchCampaigns,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                          itemCount: _campaigns.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final c = _campaigns[index];
                            final int target = (c['target_dana'] as int?) ?? 1;
                            final int terkumpul =
                                (c['dana_terkumpul'] as int?) ?? 0;
                            final double progress = target > 0
                                ? (terkumpul / target).clamp(0.0, 1.0)
                                : 0.0;
                            final int persen = (progress * 100).round();

                            return InkWell(
                              onTap: () async {
                                final updated = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => DetailDonasiScreen(
                                      campaign: c,
                                      isGuest: widget.isGuest,
                                      userId: widget.userId,
                                    ),
                                  ),
                                );
                                if (updated == true) {
                                  _fetchCampaigns();
                                }
                              },
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceWhite,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: AppTheme.badgeSoftBlue,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            (c['kategori'] ?? '').toString(),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.tealActive,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          '$persen%',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.orangeAction,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      (c['judul'] ?? '').toString(),
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.navyPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      (c['deskripsi'] ?? '').toString(),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 7,
                                        backgroundColor: AppTheme.bgSoftBlueTop,
                                        color: AppTheme.orangeAction,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Terkumpul ${_formatRupiah(terkumpul)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.navyPrimary,
                                          ),
                                        ),
                                        Text(
                                          'Target ${_formatRupiah(target)}',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppTheme.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
