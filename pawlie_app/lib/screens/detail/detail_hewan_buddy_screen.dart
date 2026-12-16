import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../auth/login_screen.dart';

class DetailHewanBuddyScreen extends StatelessWidget {
  final bool isGuest;
  const DetailHewanBuddyScreen({super.key, required this.isGuest});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Hewan'),
        backgroundColor: AppTheme.surfaceWhite,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Image.asset(
                'assets/images/buddy_pet.png',
                width: double.infinity,
                height: 240,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: double.infinity,
                  height: 240,
                  color: AppTheme.badgeSoftBlue,
                  child: const Icon(
                    Icons.pets,
                    size: 72,
                    color: AppTheme.navyPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Buddy',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'Golden Mix • Jantan • 1 Tahun • Status: Tersedia',
              style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 12),
            const Wrap(
              spacing: 8,
              children: [
                _InfoBadge(
                  text: 'Sudah Vaksin',
                  bgColor: AppTheme.badgeSoftGreen,
                  textColor: AppTheme.badgeTextGreen,
                ),
                _InfoBadge(
                  text: 'Sudah Steril',
                  bgColor: AppTheme.badgeSoftBlue,
                  textColor: AppTheme.navyPrimary,
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Tentang Buddy',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'Buddy ramah, aktif, dan mudah beradaptasi dengan orang baru. Cocok untuk rumah dengan halaman atau waktu bermain rutin.',
              style: TextStyle(
                  fontSize: 13.5, height: 1.5, color: AppTheme.textDark),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Informasi Shelter Pawlie',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Alamat: Jl. Raya Dharma Husada No. 88, Surabaya',
                    style: TextStyle(fontSize: 12.5),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Jam Kunjungan: Senin – Sabtu (09:00 – 17:00 WIB)',
                    style: TextStyle(fontSize: 12.5),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Kontak Shelter: 0812-3456-7890',
                    style: TextStyle(fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  if (isGuest) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                    return;
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Buka Form Jadwal Kunjungan untuk Buddy'),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.navyPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
                child: const Text(
                  'Jadwalkan Kunjungan ke Shelter',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  final String text;
  final Color bgColor;
  final Color textColor;

  const _InfoBadge({
    required this.text,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
