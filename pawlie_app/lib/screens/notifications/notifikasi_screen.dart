import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/api_config.dart';
import '../../core/app_theme.dart';

class NotifikasiScreen extends StatefulWidget {
  final int? userId;

  const NotifikasiScreen({super.key, this.userId});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  static const Color _navy = AppTheme.navyPrimary;
  static const Color _orange = AppTheme.orangeAction;
  static const Color _bgSoft = AppTheme.bgSoftBlueTop;
  static const Color _borderSoft = AppTheme.borderSoft;

  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  Timer? _refreshTimer;

  String get _apiUrl {
    final userId = widget.userId;
    return '${ApiConfig.baseUrl}/get_notifikasi.php${userId == null ? '' : '?user_id=$userId'}';
  }

  @override
  void initState() {
    super.initState();
    _loadNotifications();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) {
        if (mounted && !_loading) _loadNotifications(showLoading: false);
      },
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadNotifications({bool showLoading = true}) async {
    if (_refreshing) return;
    _refreshing = true;
    if (showLoading && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final res = await http
          .get(Uri.parse(_apiUrl))
          .timeout(const Duration(seconds: 6));
      final decoded = res.body.isEmpty ? null : jsonDecode(res.body);
      if (res.statusCode != 200) {
        throw Exception(
          decoded is Map
              ? (decoded['message'] ??
                      'Server mengembalikan HTTP ${res.statusCode}')
                  .toString()
              : 'Server mengembalikan HTTP ${res.statusCode}',
        );
      }
      if (decoded is! Map ||
          decoded['status'] != true ||
          decoded['data'] is! List) {
        throw Exception(
          decoded is Map
              ? (decoded['message'] ?? 'Format respons notifikasi tidak valid')
                  .toString()
              : 'Respons notifikasi kosong atau tidak valid',
        );
      }

      final list = (decoded['data'] as List<dynamic>)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      final message = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        _error = 'Gagal memuat notifikasi: $message';
        _loading = false;
      });
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _markAsRead({String? id, bool all = false}) async {
    try {
      final response = await http
          .post(
            Uri.parse(_apiUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              if (widget.userId != null) 'user_id': widget.userId,
              if (all) 'action': 'mark_all_read' else 'id': id,
            }),
          )
          .timeout(const Duration(seconds: 6));
      final decoded = jsonDecode(response.body);
      if (response.statusCode != 200 ||
          decoded is! Map ||
          decoded['status'] != true) {
        throw Exception(
          decoded is Map
              ? (decoded['message'] ?? 'Gagal memperbarui notifikasi')
                  .toString()
              : 'Respons server tidak valid',
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui notifikasi: $e')),
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      for (final item in _items) {
        if (all || item['id']?.toString() == id) {
          item['is_read'] = true;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _items.where((i) => i['is_read'] != true).length;

    return Scaffold(
      backgroundColor: _bgSoft,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _navy,
        elevation: 0.5,
        title: Row(
          children: [
            const Text(
              'Notifikasi',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            if (unreadCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _orange,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '$unreadCount baru',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (unreadCount > 0)
            TextButton(
              onPressed: () => _markAsRead(all: true),
              child: const Text(
                'Tandai dibaca',
                style: TextStyle(
                    color: _orange,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5),
              ),
            ),
          IconButton(
            onPressed: _loadNotifications,
            icon: const Icon(Icons.refresh_rounded),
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
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _orange,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _loadNotifications,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : _items.isEmpty
                  ? const Center(
                      child: Text(
                        'Belum ada notifikasi.',
                        style: TextStyle(color: Colors.black54),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadNotifications,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                        itemCount: _items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) {
                          final item = _items[idx];
                          final isRead = item['is_read'] == true;
                          final statusText =
                              (item['status_booking'] ?? 'Menunggu Pembayaran')
                                  .toString();
                          final statusLower = statusText.toLowerCase();
                          final isConfirmed = statusLower.contains('konfirm');
                          final isDone = statusLower.contains('selesai');
                          final isPaid = statusLower.contains('lunas') ||
                              statusLower.contains('berhasil');

                          Color badgeBg = const Color(0xFFEAF0F8);
                          Color badgeFg = _navy;
                          if (isConfirmed || isPaid) {
                            badgeBg = const Color(0xFFE7F6EC);
                            badgeFg = const Color(0xFF157347);
                          } else if (isDone) {
                            badgeBg = const Color(0xFFFFF1E6);
                            badgeFg = _orange;
                          }

                          return InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () =>
                                _markAsRead(id: item['id']?.toString()),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isRead
                                    ? Colors.white
                                    : const Color(0xFFFFFAF5),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isRead
                                      ? _borderSoft
                                      : _orange.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: badgeBg,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      isDone || isPaid
                                          ? Icons.check_circle_rounded
                                          : Icons.notifications_active_rounded,
                                      color: badgeFg,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                (item['judul'] ?? 'Notifikasi')
                                                    .toString(),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  color: _navy,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                            if (!isRead)
                                              Container(
                                                width: 8,
                                                height: 8,
                                                decoration: const BoxDecoration(
                                                  color: _orange,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          (item['pesan'] ?? '').toString(),
                                          style: const TextStyle(
                                            color: Colors.black87,
                                            fontSize: 12.5,
                                            height: 1.35,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 9,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: badgeBg,
                                                borderRadius:
                                                    BorderRadius.circular(99),
                                              ),
                                              child: Text(
                                                statusText,
                                                style: TextStyle(
                                                  color: badgeFg,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              (item['created_at'] ?? '')
                                                  .toString(),
                                              style: const TextStyle(
                                                color: Colors.black45,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
