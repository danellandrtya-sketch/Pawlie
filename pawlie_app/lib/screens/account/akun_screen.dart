import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../core/api_config.dart';
import '../../core/app_theme.dart';
import '../../models/user_session.dart';
import '../auth/login_screen.dart';
import '../auth/register_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../adoption/pengajuan_adopsi_screen.dart';
import '../visit/jadwal_kunjungan_screen.dart';
import 'aktivitas_screen.dart';

class AkunScreen extends StatelessWidget {
  final UserSession user;
  final ValueChanged<UserSession> onUserUpdated;

  const AkunScreen({
    super.key,
    required this.user,
    required this.onUserUpdated,
  });

  Future<void> _editName(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _EditNameDialog(user: user),
    );
    if (name == null || name == user.nama) return;
    onUserUpdated(
      UserSession(
        id: user.id,
        nama: name,
        email: user.email,
        noHp: user.noHp,
        isGuest: user.isGuest,
      ),
    );
  }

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
            Material(
              color: AppTheme.surfaceWhite,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: isGuest ? null : () => _editName(context),
                child: Padding(
                  padding: const EdgeInsets.all(18),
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
                            if (!isGuest) ...[
                              const SizedBox(height: 6),
                              const Text(
                                'Ketuk untuk mengedit nama',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.tealActive,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (!isGuest)
                        const Icon(
                          Icons.edit_outlined,
                          color: AppTheme.navyPrimary,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (isGuest) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.badgeSoftBlue,
                      AppTheme.bgSoftBlueBottom,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.surfaceWhite.withValues(alpha: 0.9),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Masuk untuk Akses Penuh',
                      style: TextStyle(
                        color: AppTheme.navyPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Simpan jadwal kunjungan shelter, pengajuan adopsi, dan riwayat donasimu.',
                      style: TextStyle(
                        color: AppTheme.textDark,
                        fontSize: 13,
                        height: 1.4,
                      ),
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
                              backgroundColor: AppTheme.navyPrimary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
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
                              foregroundColor: AppTheme.navyPrimary,
                              side: const BorderSide(
                                color: Color(0xFFD8CAD4),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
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
                icon: Icons.event_available_outlined,
                title: 'Jadwalkan Kunjungan Shelter',
                subtitle: 'Atur waktu untuk melihat hewan di shelter',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => JadwalKunjunganScreen(userId: user.id),
                  ),
                ),
              ),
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

class _EditNameDialog extends StatefulWidget {
  final UserSession user;

  const _EditNameDialog({required this.user});

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.user.nama);
  final _passwordController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false) || _saving) return;
    final userId = widget.user.id;
    if (userId == null || userId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Akun tidak valid. Silakan masuk kembali.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/update_profile.php'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'user_id': userId,
              'nama': _nameController.text.trim(),
              'current_password': _passwordController.text,
            }),
          )
          .timeout(const Duration(seconds: 10));
      final decoded = jsonDecode(response.body);
      if (response.statusCode != 200 ||
          decoded is! Map ||
          decoded['status'] != true ||
          decoded['nama'] is! String) {
        throw Exception(
          decoded is Map
              ? (decoded['message'] ?? 'Nama akun gagal diperbarui').toString()
              : 'Respons server tidak valid',
        );
      }

      if (!mounted) return;
      Navigator.pop(context, decoded['nama'] as String);
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui nama: $message')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit nama akun'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                maxLength: 100,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama lengkap'),
                validator: (value) {
                  final name = (value ?? '').trim();
                  if (name.isEmpty) return 'Nama wajib diisi.';
                  if (name.runes.length > 100) {
                    return 'Nama maksimal 100 karakter.';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Kata sandi saat ini',
                ),
                validator: (value) => (value ?? '').isEmpty
                    ? 'Masukkan kata sandi untuk mengonfirmasi perubahan.'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan'),
        ),
      ],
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
      child: Material(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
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
      ),
    );
  }
}
