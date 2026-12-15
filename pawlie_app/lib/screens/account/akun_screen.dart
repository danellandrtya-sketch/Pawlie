import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../models/user_session.dart';
import '../auth/login_screen.dart';
import '../auth/register_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../adoption/pengajuan_adopsi_screen.dart';
import 'aktivitas_screen.dart';

class AkunScreen extends StatelessWidget {
  final UserSession user;

  const AkunScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final isGuest = user.isGuest;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Akun Saya'),
        backgroundColor: AppTheme.bgSoftBlueTop,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppTheme.badgeSoftBlue,
                    child: Icon(
                      isGuest ? Icons.person_outline : Icons.person,
                      size: 30,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.nama,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.email,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textMuted,
                          ),
                        ),
                        if (user.noHp != null && user.noHp!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            user.noHp!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (isGuest) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.navyPrimary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Masuk untuk Akses Penuh',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Simpan jadwal kunjungan shelter, pengajuan adopsi, dan riwayat donasimu.',
                      style: TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const LoginScreen(),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.orangeAction,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: const Text('Masuk'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const RegisterScreen(),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white54),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: const Text('Daftar'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            if (!isGuest) ...[
              const SizedBox(height: 20),
              const Text(
                'Aktivitas & Riwayat',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              _AccountMenuTile(
                icon: Icons.volunteer_activism_outlined,
                title: 'Proses Adopsi',
                subtitle:
                    'Lanjutkan pengajuan, pembayaran ongkir, dan sertifikat',
                onTap: () {
                  final userId = user.id;
                  if (userId == null || userId <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text('Silakan masuk untuk melihat proses adopsi.'),
                      ),
                    );
                    return;
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PengajuanAdopsiScreen(userId: userId),
                    ),
                  );
                },
              ),
              _AccountMenuTile(
                icon: Icons.event_available_outlined,
                title: 'Riwayat Kunjungan Shelter',
                subtitle: 'Jadwal kunjungan ke shelter Pawlie',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AktivitasScreen(
                      type: 'kunjungan',
                      title: 'Riwayat Kunjungan Shelter',
                      userId: user.id,
                    ),
                  ),
                ),
              ),
              _AccountMenuTile(
                icon: Icons.favorite_border,
                title: 'Pengajuan Adopsi',
                subtitle: 'Status pengajuan adopsi hewan',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AktivitasScreen(
                      type: 'adopsi',
                      title: 'Pengajuan Adopsi',
                      userId: user.id,
                    ),
                  ),
                ),
              ),
              _AccountMenuTile(
                icon: Icons.medical_services_outlined,
                title: 'Booking Perawatan',
                subtitle: 'Jadwal grooming & layanan kesehatan',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AktivitasScreen(
                      type: 'booking',
                      title: 'Booking Perawatan',
                      userId: user.id,
                    ),
                  ),
                ),
              ),
              _AccountMenuTile(
                icon: Icons.volunteer_activism_outlined,
                title: 'Riwayat Donasi',
                subtitle: 'Catatan dukungan kampanye shelter',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AktivitasScreen(
                      type: 'donasi',
                      title: 'Riwayat Donasi',
                      userId: user.id,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const OnboardingScreen(),
                      ),
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.logout, color: Colors.redAccent),
                  label: const Text(
                    'Keluar dari Akun',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.redAccent),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AccountMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AccountMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        leading: Icon(icon, color: AppTheme.navyPrimary),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
        ),
        trailing: const Icon(Icons.chevron_right, color: AppTheme.textMuted),
        onTap: onTap,
      ),
    );
  }
}
