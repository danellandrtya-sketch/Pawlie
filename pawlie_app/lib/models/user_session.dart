class UserSession {
  final int? id;
  final String nama;
  final String email;
  final String? noHp;
  final bool isGuest;

  const UserSession({
    this.id,
    required this.nama,
    required this.email,
    this.noHp,
    this.isGuest = true,
  });

  factory UserSession.guest() {
    return const UserSession(
      id: null,
      nama: 'Tamu (Guest Mode)',
      email: 'Belum masuk akun',
      noHp: null,
      isGuest: true,
    );
  }

  factory UserSession.fromJson(Map<String, dynamic> json) {
    return UserSession(
      id: json['id'] is int ? json['id'] : int.tryParse(''),
      nama: (json['nama'] ?? json['name'] ?? 'Pengguna Pawlie').toString(),
      email: (json['email'] ?? '').toString(),
      noHp: json['no_hp']?.toString(),
      isGuest: false,
    );
  }
}