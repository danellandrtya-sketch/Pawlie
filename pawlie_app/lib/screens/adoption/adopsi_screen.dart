import '../../widgets/pet_photo_widgets.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/api_config.dart';
import '../../core/app_theme.dart';
import '../auth/login_screen.dart';
import 'detail_hewan_screen.dart';
import 'pengajuan_adopsi_screen.dart';

class AdopsiScreen extends StatefulWidget {
  final bool isGuest;
  final int? userId;
  final VoidCallback onBackToBeranda;

  const AdopsiScreen({
    super.key,
    required this.isGuest,
    this.userId,
    required this.onBackToBeranda,
  });

  @override
  State<AdopsiScreen> createState() => _AdopsiScreenState();
}

class _AdopsiScreenState extends State<AdopsiScreen> {
  final TextEditingController _searchController = TextEditingController();
  final List<String> _categories = ['Semua', 'Anjing', 'Kucing'];
  final Set<String> _favoriteIds = {};

  List<Map<String, dynamic>> _pets = [];
  bool _isLoading = true;
  String? _errorMessage;

  String _selectedCategory = 'Semua';
  String _selectedGender = 'Semua';
  String _selectedAgeGroup = 'Semua';
  String _selectedBreed = 'Semua';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchPetsFromDb();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  double _parseAgeYears(String usiaText) {
    final match = RegExp(r'(\d+(?:[.,]\d+)?)').firstMatch(usiaText);
    if (match == null) return 0.0;
    final normalized = match.group(1)!.replaceAll(',', '.');
    return double.tryParse(normalized) ?? 0.0;
  }

  Future<void> _fetchPetsFromDb() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response =
          await http.get(Uri.parse('${ApiConfig.baseUrl}/get_hewan.php'));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        if (decoded['status'] == true && decoded['data'] is List) {
          final List<dynamic> rawList = decoded['data'] as List<dynamic>;
          setState(() {
            _pets = rawList.map((item) {
              final map = Map<String, dynamic>.from(item as Map);
              final kategori = (map['kategori'] ?? 'Anjing').toString();
              map['icon'] = kategori.toLowerCase().contains('kucing')
                  ? Icons.cruelty_free_rounded
                  : Icons.pets_rounded;
              map['usiaTahun'] = _parseAgeYears((map['usia'] ?? '').toString());
              return map;
            }).toList();
            _isLoading = false;
          });
          return;
        }
      }
      setState(() {
        _errorMessage = 'Gagal memuat data hewan dari db_pawlie.';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Tidak dapat terhubung ke API db_pawlie: $e';
        _isLoading = false;
      });
    }
  }

  List<String> get _availableBreeds {
    final source = _selectedCategory == 'Semua'
        ? _pets
        : _pets.where((p) => p['kategori'] == _selectedCategory).toList();
    final breeds = source
        .map((p) => (p['ras'] ?? '').toString().trim())
        .where((b) => b.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return ['Semua', ...breeds];
  }

  List<Map<String, dynamic>> get _filteredPets {
    return _pets.where((pet) {
      final matchesCategory =
          _selectedCategory == 'Semua' || pet['kategori'] == _selectedCategory;
      final matchesGender =
          _selectedGender == 'Semua' || pet['jenis_kelamin'] == _selectedGender;
      final matchesBreed =
          _selectedBreed == 'Semua' || pet['ras'] == _selectedBreed;

      final double age = (pet['usiaTahun'] as num?)?.toDouble() ?? 0.0;
      bool matchesAge = true;
      if (_selectedAgeGroup == '< 2 Tahun') {
        matchesAge = age < 2.0;
      } else if (_selectedAgeGroup == '>= 2 Tahun') {
        matchesAge = age >= 2.0;
      }

      final q = _searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          (pet['nama'] ?? '').toString().toLowerCase().contains(q) ||
          (pet['ras'] ?? '').toString().toLowerCase().contains(q) ||
          (pet['deskripsi'] ?? '').toString().toLowerCase().contains(q);

      return matchesCategory &&
          matchesGender &&
          matchesBreed &&
          matchesAge &&
          matchesQuery;
    }).toList();
  }

  void _openFilterSheet() {
    String tempGender = _selectedGender;
    String tempAgeGroup = _selectedAgeGroup;
    String tempBreed =
        _availableBreeds.contains(_selectedBreed) ? _selectedBreed : 'Semua';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final breeds = _availableBreeds;
            final safeBreed = breeds.contains(tempBreed) ? tempBreed : 'Semua';

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Filter Hewan Adopsi',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.navyPrimary,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            tempGender = 'Semua';
                            tempAgeGroup = 'Semua';
                            tempBreed = 'Semua';
                          });
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Jenis Kelamin',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: ['Semua', 'Jantan', 'Betina'].map((g) {
                      final active = tempGender == g;
                      return ChoiceChip(
                        label: Text(g),
                        selected: active,
                        onSelected: (_) => setModalState(() => tempGender = g),
                        selectedColor: AppTheme.navyPrimary,
                        backgroundColor: AppTheme.surfaceWhite,
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: active ? Colors.white : AppTheme.navyPrimary,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Rentang Umur',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: ['Semua', '< 2 Tahun', '>= 2 Tahun'].map((age) {
                      final active = tempAgeGroup == age;
                      return ChoiceChip(
                        label: Text(age),
                        selected: active,
                        onSelected: (_) =>
                            setModalState(() => tempAgeGroup = age),
                        selectedColor: AppTheme.navyPrimary,
                        backgroundColor: AppTheme.surfaceWhite,
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: active ? Colors.white : AppTheme.navyPrimary,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Ras',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: safeBreed,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppTheme.surfaceWhite,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: breeds.map((breed) {
                      return DropdownMenuItem<String>(
                        value: breed,
                        child: Text(breed),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setModalState(() => tempBreed = val);
                      }
                    },
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _selectedGender = tempGender;
                          _selectedAgeGroup = tempAgeGroup;
                          _selectedBreed = safeBreed;
                        });
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.orangeAction,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        'Terapkan Filter',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredPets;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Adopsi Hewan'),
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
            onPressed: _fetchPetsFromDb,
            icon: const Icon(Icons.refresh, color: AppTheme.navyPrimary),
            tooltip: 'Muat Ulang',
          ),
          IconButton(
            onPressed: _openFilterSheet,
            icon: const Icon(Icons.filter_alt_outlined,
                color: AppTheme.navyPrimary),
            tooltip: 'Filter',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.volunteer_activism_rounded,
                    color: AppTheme.orangeAction,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Sudah survei dan ingin lanjut mengadopsi?',
                      style: TextStyle(
                        color: AppTheme.navyPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      if (widget.isGuest) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        );
                        return;
                      }
                      if (widget.userId == null || widget.userId! <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                'Silakan masuk untuk melihat proses adopsi.'),
                          ),
                        );
                        return;
                      }
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PengajuanAdopsiScreen(
                            userId: widget.userId!,
                          ),
                        ),
                      );
                    },
                    child: const Text('Proses'),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Cari nama, ras, atau deskripsi hewan...',
                hintStyle:
                    const TextStyle(fontSize: 13.5, color: AppTheme.textMuted),
                prefixIcon: const Icon(Icons.search, color: AppTheme.textMuted),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon:
                            const Icon(Icons.clear, color: AppTheme.textMuted),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppTheme.surfaceWhite,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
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
                final category = _categories[index];
                final isSelected = _selectedCategory == category;
                return ChoiceChip(
                  label: Text(category),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() {
                      _selectedCategory = category;
                      _selectedBreed = 'Semua';
                    });
                  },
                  selectedColor: AppTheme.orangeAction,
                  backgroundColor: AppTheme.surfaceWhite,
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : AppTheme.navyPrimary,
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
                              Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style:
                                    const TextStyle(color: AppTheme.textMuted),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: _fetchPetsFromDb,
                                child: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : items.isEmpty
                        ? const Center(
                            child: Text(
                              'Hewan tidak ditemukan',
                              style: TextStyle(
                                  color: AppTheme.textMuted, fontSize: 14),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _fetchPetsFromDb,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                              itemCount: items.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final pet = items[index];
                                final id = pet['id'].toString();
                                final isFav = _favoriteIds.contains(id);

                                return InkWell(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => DetailHewanScreen(
                                          pet: pet,
                                          isGuest: widget.isGuest,
                                          userId: widget.userId,
                                        ),
                                      ),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(18),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppTheme.surfaceWhite,
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        PetCatalogPhotoBox(
                                          photos: extractPetPhotos(
                                            pet['fotos'],
                                            pet['foto'],
                                          ),
                                          fallbackIcon: Icons.pets_rounded,
                                          fallbackColor:
                                              const Color(0xFF16294A),
                                          width: 84,
                                          height: 114,
                                          radius: 16,
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      (pet['nama'] ?? '')
                                                          .toString(),
                                                      style: const TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: AppTheme
                                                            .navyPrimary,
                                                      ),
                                                    ),
                                                  ),
                                                  GestureDetector(
                                                    onTap: () {
                                                      setState(() {
                                                        if (isFav) {
                                                          _favoriteIds
                                                              .remove(id);
                                                        } else {
                                                          _favoriteIds.add(id);
                                                        }
                                                      });
                                                    },
                                                    child: Icon(
                                                      isFav
                                                          ? Icons.favorite
                                                          : Icons
                                                              .favorite_border,
                                                      size: 22,
                                                      color: isFav
                                                          ? AppTheme
                                                              .orangeAction
                                                          : AppTheme.textMuted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                '${pet['ras'] ?? '-'} • ${pet['usia'] ?? '-'}',
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  color: AppTheme.textMuted,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                '${pet['jenis_kelamin'] ?? '-'} • ${pet['status'] ?? 'Tersedia'}',
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  color: AppTheme.navyPrimary,
                                                  fontWeight: FontWeight.w500,
                                                ),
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
          ),
        ],
      ),
    );
  }
}
