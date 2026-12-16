import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/api_config.dart';
import '../../core/app_theme.dart';
import '../../widgets/pet_photo_widgets.dart';
import '../adoption/detail_hewan_screen.dart';
import '../notifications/notifikasi_screen.dart';

class BerandaScreen extends StatelessWidget {
  final bool isGuest;
  final int? userId;
  final ValueChanged<int> onSwitchTab;

  const BerandaScreen({
    super.key,
    required this.isGuest,
    this.userId,
    required this.onSwitchTab,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isGuest
                              ? 'Halo, Pecinta Hewan!'
                              : 'Halo, Sahabat Pawlie!',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: AppTheme.navyPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Temukan sahabat baru & rawat hewan kesayanganmu',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _NotificationBell(userId: userId),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceWhite,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.badgeSoftBlue,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: AppTheme.navyPrimary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lokasi Shelter Pawlie',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Wonokromo, Surabaya',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: AppTheme.navyPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.badgeSoftBlue,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Buka 09.00 - 17.00',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.tealActive,
                          fontWeight: FontWeight.w600,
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
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.badgeSoftBlue,
                      AppTheme.bgSoftBlueBottom,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: AppTheme.surfaceWhite.withValues(alpha: 0.9),
                  ),
                ),
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned(
                      right: -42,
                      bottom: -62,
                      child: Container(
                        width: 150,
                        height: 150,
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceWhite.withValues(alpha: 0.4),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Adopsi Bertanggung Jawab',
                          style: TextStyle(
                            color: AppTheme.navyPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Kenali calon sahabatmu langsung di Shelter Wonokromo, Surabaya.',
                          style: TextStyle(
                            color: AppTheme.textDark,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton(
                          onPressed: () => onSwitchTab(1),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.navyPrimary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: const Text(
                            'Lihat Hewan Siap Adopsi',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _QuickActionItem(
                    icon: Icons.pets_rounded,
                    label: 'Adopsi',
                    onTap: () => onSwitchTab(1),
                  ),
                  _QuickActionItem(
                    icon: Icons.medical_services_rounded,
                    label: 'Perawatan',
                    onTap: () => onSwitchTab(2),
                  ),
                  _QuickActionItem(
                    icon: Icons.volunteer_activism_rounded,
                    label: 'Donasi',
                    onTap: () => onSwitchTab(3),
                  ),
                  _QuickActionItem(
                    icon: Icons.person_rounded,
                    label: 'Akun',
                    onTap: () => onSwitchTab(4),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Hewan Siap Diadopsi',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: () => onSwitchTab(1),
                    child: const Text('Lihat Semua'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _FeaturedPetsPreview(
                isGuest: isGuest,
                userId: userId,
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Perawatan Populer',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: () => onSwitchTab(2),
                    child: const Text('Lihat Paket'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceWhite,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.badgeSoftBlue,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.clean_hands_rounded,
                        color: AppTheme.tealActive,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Basic Grooming & Cek Kutu',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Mulai Rp 75.000 • Shelter Wonokromo',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => onSwitchTab(2),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.navyPrimary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text('Pilih'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Kampanye Donasi Mendesak',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceWhite,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pakan & Vaksinasi Kucing Rescue Wonokromo',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: const LinearProgressIndicator(
                        value: 0.68,
                        minHeight: 8,
                        backgroundColor: AppTheme.badgeSoftBlue,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppTheme.tealActive,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Terkumpul Rp 3.400.000 / Rp 5.000.000',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textMuted,
                          ),
                        ),
                        TextButton(
                          onPressed: () => onSwitchTab(3),
                          child: const Text(
                            'Donasi',
                            style: TextStyle(
                              color: AppTheme.orangeAction,
                              fontWeight: FontWeight.w700,
                            ),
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
      ),
    );
  }
}

class _NotificationBell extends StatefulWidget {
  final int? userId;

  const _NotificationBell({required this.userId});

  @override
  State<_NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<_NotificationBell> {
  int _unreadCount = 0;
  bool _isLoading = false;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadUnreadCount();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _loadUnreadCount(),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadUnreadCount() async {
    if (_isLoading) return;
    _isLoading = true;
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/get_notifikasi.php');
      final response = await http
          .get(
            widget.userId == null
                ? uri
                : uri.replace(
                    queryParameters: {'user_id': widget.userId.toString()},
                  ),
          )
          .timeout(const Duration(seconds: 6));
      final decoded = jsonDecode(response.body);
      if (response.statusCode != 200 ||
          decoded is! Map ||
          decoded['status'] != true) {
        throw Exception(
          decoded is Map
              ? (decoded['message'] ?? 'Gagal memuat jumlah notifikasi')
                  .toString()
              : 'Respons server notifikasi tidak valid',
        );
      }

      final unreadCount =
          int.tryParse(decoded['unread_count']?.toString() ?? '');
      if (unreadCount == null) {
        throw const FormatException('Jumlah notifikasi belum tersedia');
      }
      if (mounted) setState(() => _unreadCount = unreadCount);
    } catch (error) {
      debugPrint('Gagal memperbarui badge notifikasi: $error');
    } finally {
      _isLoading = false;
    }
  }

  Future<void> _openNotifications() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => NotifikasiScreen(userId: widget.userId),
      ),
    );
    if (mounted) _loadUnreadCount();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
      ),
      child: IconButton(
        onPressed: _openNotifications,
        icon: Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(
              Icons.notifications_none_rounded,
              color: AppTheme.navyPrimary,
            ),
            if (_unreadCount > 0)
              Positioned(
                top: -8,
                right: -9,
                child: Container(
                  constraints:
                      const BoxConstraints(minWidth: 17, minHeight: 17),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppTheme.orangeAction,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    _unreadCount > 99 ? '99+' : '$_unreadCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 74,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceWhite,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.navyPrimary, size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedPetsPreview extends StatefulWidget {
  final bool isGuest;
  final int? userId;

  const _FeaturedPetsPreview({required this.isGuest, required this.userId});

  @override
  State<_FeaturedPetsPreview> createState() => _FeaturedPetsPreviewState();
}

class _FeaturedPetsPreviewState extends State<_FeaturedPetsPreview> {
  late Future<List<Map<String, dynamic>>> _petsFuture;

  @override
  void initState() {
    super.initState();
    _petsFuture = _loadPets();
  }

  Future<List<Map<String, dynamic>>> _loadPets() async {
    final response = await http
        .get(Uri.parse('${ApiConfig.baseUrl}/get_hewan.php'))
        .timeout(const Duration(seconds: 10));
    final decoded = jsonDecode(response.body);
    if (response.statusCode != 200 ||
        decoded is! Map ||
        decoded['status'] != true ||
        decoded['data'] is! List) {
      throw Exception(
        decoded is Map
            ? (decoded['message'] ?? 'Gagal memuat hewan').toString()
            : 'Respons data hewan tidak valid',
      );
    }

    return (decoded['data'] as List)
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .where((pet) {
          final status = (pet['status'] ?? '').toString().toLowerCase();
          return status != 'teradopsi' && status != 'tidak tersedia';
        })
        .take(2)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _petsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 180,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return SizedBox(
            height: 180,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Hewan belum dapat dimuat.',
                    style: TextStyle(color: AppTheme.textMuted),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _petsFuture = _loadPets());
                    },
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        final pets = snapshot.data ?? const <Map<String, dynamic>>[];
        if (pets.isEmpty) {
          return const SizedBox(
            height: 120,
            child: Center(
              child: Text(
                'Belum ada hewan tersedia saat ini.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            ),
          );
        }

        return Row(
          children: [
            for (var index = 0; index < pets.length; index++) ...[
              if (index > 0) const SizedBox(width: 12),
              Expanded(
                child: _PetPreviewCard(
                  pet: pets[index],
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DetailHewanScreen(
                          pet: pets[index],
                          isGuest: widget.isGuest,
                          userId: widget.userId,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _PetPreviewCard extends StatelessWidget {
  final Map<String, dynamic> pet;
  final VoidCallback onTap;

  const _PetPreviewCard({required this.pet, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final photos = extractPetPhotos(pet['fotos'], pet['foto']);
    final photoUrl = photos.isEmpty ? null : photos.first;
    final icon =
        (pet['kategori'] ?? '').toString().toLowerCase().contains('kucing')
            ? Icons.cruelty_free_rounded
            : Icons.pets_rounded;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surfaceWhite,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 90,
                width: double.infinity,
                color: AppTheme.badgeSoftBlue,
                child: photoUrl == null
                    ? Icon(icon, size: 40, color: AppTheme.navyPrimary)
                    : Image.network(
                        photoUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Icon(
                          icon,
                          size: 40,
                          color: AppTheme.navyPrimary,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              (pet['nama'] ?? 'Hewan').toString(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${pet['ras'] ?? pet['kategori'] ?? '-'} • ${pet['usia'] ?? '-'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppTheme.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.badgeSoftBlue,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                (pet['status'] ?? 'Tersedia').toString(),
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppTheme.tealActive,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
