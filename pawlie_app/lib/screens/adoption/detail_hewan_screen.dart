import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../auth/login_screen.dart';
import '../visit/jadwal_kunjungan_screen.dart';
import 'pengajuan_adopsi_screen.dart';

class DetailHewanScreen extends StatefulWidget {
  final Map<String, dynamic> pet;
  final bool isGuest;
  final int? userId;

  const DetailHewanScreen({
    super.key,
    required this.pet,
    required this.isGuest,
    this.userId,
  });

  @override
  State<DetailHewanScreen> createState() => _DetailHewanScreenState();
}

class _DetailHewanScreenState extends State<DetailHewanScreen> {
  Widget _buildPetImage(
    String fotoUrl,
    IconData fallbackIcon, {
    double iconSize = 72,
  }) {
    final clean = fotoUrl.trim();
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return Image.network(
        clean,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(
            child: CircularProgressIndicator(strokeWidth: 2),
          );
        },
        errorBuilder: (_, __, ___) => Center(
          child: Icon(
            fallbackIcon,
            size: iconSize,
            color: AppTheme.navyPrimary,
          ),
        ),
      );
    }

    return Center(
      child: Icon(
        fallbackIcon,
        size: iconSize,
        color: AppTheme.navyPrimary,
      ),
    );
  }

  List<String> _petPhotoUrls(Map<String, dynamic> pet) {
    final candidates = <String>[];
    final rawPhotos = pet['fotos'];
    if (rawPhotos is Iterable && rawPhotos is! String) {
      candidates.addAll(rawPhotos.map((photo) => photo.toString()));
    }

    final rawPhoto = pet['foto'];
    if (rawPhoto is String) {
      candidates.addAll(rawPhoto.split(RegExp(r'[|,]')));
    }

    return candidates
        .map((photo) => photo.trim())
        .where((photo) => photo.isNotEmpty)
        .toSet()
        .toList();
  }

  bool _isFavorite = false;
  int _currentPhotoIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pet = widget.pet;
    final String nama = (pet['nama'] ?? 'Hewan').toString();
    final String kategori = (pet['kategori'] ?? 'Anjing').toString();
    final String ras = (pet['ras'] ?? '-').toString();
    final String usia = (pet['usia'] ?? '-').toString();
    final String gender = (pet['jenis_kelamin'] ?? 'Jantan').toString();
    final String status = (pet['status'] ?? 'Tersedia').toString();
    final String deskripsi = (pet['deskripsi'] ?? '').toString();
    final bool isVaccinated = pet['sudah_vaksin'] == true;
    final bool isSterilized = pet['sudah_steril'] == true;
    final bool isMale = gender.toLowerCase().contains('jantan');
    final photoUrls = _petPhotoUrls(pet);
    final IconData icon = (pet['icon'] as IconData?) ??
        (kategori.toLowerCase().contains('kucing')
            ? Icons.cruelty_free_rounded
            : Icons.pets_rounded);

    return Scaffold(
      appBar: AppBar(
        title: Text('Detail $nama'),
        backgroundColor: AppTheme.bgSoftBlueTop,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppTheme.navyPrimary),
          tooltip: 'Kembali ke Katalog',
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              key: const ValueKey('pet-photo-gallery'),
              aspectRatio: 4 / 5,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: photoUrls.isEmpty
                          ? Container(
                              color: AppTheme.badgeSoftBlue,
                              child: _buildPetImage('', icon, iconSize: 92),
                            )
                          : PageView.builder(
                              itemCount: photoUrls.length,
                              onPageChanged: (index) {
                                setState(() => _currentPhotoIndex = index);
                              },
                              itemBuilder: (context, index) => Container(
                                color: AppTheme.badgeSoftBlue,
                                child: _buildPetImage(
                                  photoUrls[index],
                                  icon,
                                  iconSize: 92,
                                ),
                              ),
                            ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: InkWell(
                      onTap: () => setState(() => _isFavorite = !_isFavorite),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceWhite.withValues(alpha: 0.92),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _isFavorite ? Icons.favorite : Icons.favorite_border,
                          size: 20,
                          color: _isFavorite
                              ? AppTheme.orangeAction
                              : AppTheme.navyPrimary,
                        ),
                      ),
                    ),
                  ),
                  if (photoUrls.length > 1)
                    Positioned(
                      bottom: 13,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color:
                                AppTheme.surfaceWhite.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${_currentPhotoIndex + 1} / ${photoUrls.length}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.navyPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceWhite.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.near_me_rounded,
                              size: 13, color: AppTheme.navyPrimary),
                          SizedBox(width: 4),
                          Text(
                            'Wonokromo, Surabaya',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.navyPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  nama,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navyPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppTheme.badgeSoftBlue,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isMale ? Icons.male_rounded : Icons.female_rounded,
                    size: 16,
                    color: AppTheme.tealActive,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEFE6),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.auto_awesome,
                          size: 12, color: AppTheme.orangeAction),
                      SizedBox(width: 4),
                      Text(
                        'Pilihan Shelter',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.orangeAction,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Row(
              children: [
                Icon(Icons.location_on_outlined,
                    size: 15, color: AppTheme.textMuted),
                SizedBox(width: 4),
                Text(
                  'Shelter Pawlie • Wonokromo, Surabaya',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                const _TagPill(
                  icon: Icons.sentiment_satisfied_alt_rounded,
                  label: 'Ramah & Jinak',
                  bgColor: AppTheme.badgeSoftGreen,
                  fgColor: AppTheme.badgeTextGreen,
                ),
                _TagPill(
                  icon: Icons.verified_rounded,
                  label: isVaccinated ? 'Vaksin Lengkap' : 'Jadwal Vaksin',
                  bgColor: AppTheme.badgeSoftBlue,
                  fgColor: AppTheme.tealActive,
                ),
                const _TagPill(
                  icon: Icons.bolt_rounded,
                  label: 'Aktif & Adaptif',
                  bgColor: AppTheme.badgeSoftYellow,
                  fgColor: AppTheme.badgeTextYellow,
                ),
                _TagPill(
                  icon: Icons.health_and_safety_rounded,
                  label: isSterilized ? 'Sudah Steril' : 'Belum Steril',
                  bgColor: AppTheme.badgeSoftPink,
                  fgColor: AppTheme.badgeTextPink,
                ),
              ],
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.35,
              children: [
                _SpecTile(
                  icon: Icons.cake_outlined,
                  label: 'USIA',
                  value: usia,
                ),
                _SpecTile(
                  icon: Icons.pets_outlined,
                  label: 'STATUS',
                  value: status,
                ),
                _SpecTile(
                  icon: Icons.wc_rounded,
                  label: 'KELAMIN',
                  value: gender,
                ),
                _SpecTile(
                  icon: Icons.shield_outlined,
                  label: 'RAS',
                  value: ras,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.menu_book_rounded,
                          size: 18, color: AppTheme.navyPrimary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Cerita & Karakter $nama',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navyPrimary,
                          ),
                        ),
                      ),
                      const Icon(Icons.auto_awesome,
                          size: 16, color: AppTheme.orangeAction),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    deskripsi.isNotEmpty
                        ? deskripsi
                        : '$nama adalah$kategori ras $ras berjenis kelamin$gender yang sangat ramah dan penyayang. Saat ini dirawat di Shelter Pawlie Wonokromo, Surabaya dan siap menjadi sahabat barumu.',
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.bgSoftBlueTop,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.mood_rounded,
                            size: 18, color: AppTheme.navyPrimary),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Tingkat Kasih Sayang',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.navyPrimary,
                            ),
                          ),
                        ),
                        Row(
                          children: List.generate(
                            5,
                            (_) => const Padding(
                              padding: EdgeInsets.only(left: 2),
                              child: Icon(Icons.favorite,
                                  size: 14, color: AppTheme.orangeAction),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.medical_information_outlined,
                          size: 18, color: AppTheme.navyPrimary),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Kesehatan & Rekam Medis',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.navyPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.badgeSoftGreen,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text(
                          'Prima',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.badgeTextGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _MedicalRow(
                    icon: Icons.vaccines_outlined,
                    title: isVaccinated
                        ? 'Vaksinasi Dasar Lengkap'
                        : 'Terjadwal Vaksinasi Dasar',
                    subtitle: isVaccinated
                        ? 'Tercatat pada buku medis shelter'
                        : 'Akan dilengkapi tim medis shelter',
                  ),
                  const SizedBox(height: 10),
                  _MedicalRow(
                    icon: Icons.verified_user_outlined,
                    title:
                        isSterilized ? 'Sterilisasi Selesai' : 'Belum Disteril',
                    subtitle: isSterilized
                        ? 'Pemulihan tuntas tanpa komplikasi'
                        : 'Dapat dikonsultasikan saat kunjungan',
                  ),
                  const SizedBox(height: 10),
                  const _MedicalRow(
                    icon: Icons.medication_outlined,
                    title: 'Bebas Kutu & Obat Cacing',
                    subtitle: 'Pemberian profilaksis berkala di shelter',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'SHELTER PENGASUH',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      Text(
                        'Buka 09.00 - 17.00',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.tealActive,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: const BoxDecoration(
                          color: AppTheme.badgeSoftBlue,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.home_work_rounded,
                            color: AppTheme.navyPrimary),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Shelter Pawlie Wonokromo',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.navyPrimary,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Verified Shelter • Surabaya',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.tealActive,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        if (widget.isGuest || (widget.userId ?? 0) <= 0) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const LoginScreen()),
                          );
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PengajuanAdopsiScreen(
                                userId: widget.userId!,
                                initialPet: widget.pet,
                              ),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.navyPrimary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: Text(
                        widget.isGuest || (widget.userId ?? 0) <= 0
                            ? 'Masuk untuk Mengajukan Adopsi'
                            : 'Ajukan Adopsi Online',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => JadwalKunjunganScreen(
                            userId:
                                (widget.userId ?? 0) > 0 ? widget.userId : null,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.event_available_outlined),
                      label: const Text('Jadwalkan Kunjungan Shelter'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.navyPrimary,
                        side: const BorderSide(color: AppTheme.navyPrimary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bgColor;
  final Color fgColor;

  const _TagPill({
    required this.icon,
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fgColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SpecTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: AppTheme.badgeSoftBlue,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: AppTheme.navyPrimary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navyPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MedicalRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _MedicalRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.bgSoftBlueTop,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.surfaceWhite,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppTheme.tealActive),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navyPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
