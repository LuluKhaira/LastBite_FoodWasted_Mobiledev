/// Model metadata kategori dari API (`GET /api/kategori`),
/// termasuk `icon` (emoji), flag `peringatan_sensitif`, dan `pesan_peringatan` yang diatur admin.
class KategoriInfo {
  final int id;
  final String nama;
  final String tipe;
  final String? icon;
  final bool peringatanSensitif;
  final String? pesanPeringatan;

  const KategoriInfo({
    required this.id,
    required this.nama,
    required this.tipe,
    this.icon,
    required this.peringatanSensitif,
    this.pesanPeringatan,
  });

  factory KategoriInfo.fromJson(Map<String, dynamic> j) {
    final pesan = j['pesan_peringatan']?.toString().trim();
    final ikon = j['icon']?.toString().trim();
    return KategoriInfo(
      id: (j['id'] as num?)?.toInt() ?? 0,
      nama: (j['nama'] ?? '').toString().trim(),
      tipe: (j['tipe'] ?? 'dimakan').toString().trim(),
      icon: (ikon != null && ikon.isNotEmpty) ? ikon : null,
      peringatanSensitif: j['peringatan_sensitif'] == true ||
          j['peringatan_sensitif'] == 1,
      pesanPeringatan: (pesan != null && pesan.isNotEmpty) ? pesan : null,
    );
  }

  /// Cari kecocokan persis berdasarkan nama tab di halaman toko.
  static KategoriInfo? cariUntukTabToko(
    List<KategoriInfo> daftar,
    String tabNama,
  ) {
    final target = tabNama.trim().toLowerCase();
    for (final k in daftar) {
      if (k.nama.toLowerCase() == target) return k;
    }
    if (target == 'bahan & olahan dapur') {
      for (final k in daftar) {
        if (k.nama.toLowerCase() == 'olahan dapur') return k;
      }
    }
    return null;
  }

  /// Format label tab dengan emoji dari API bila tersedia (contoh: "🧺 Olahan Dapur").
  static String formatLabelDenganIcon(
    List<KategoriInfo> daftar,
    String nama,
  ) {
    final info = cariUntukTabToko(daftar, nama);
    final ikon = info?.icon;
    if (ikon != null && ikon.isNotEmpty) {
      return '$ikon $nama';
    }
    return nama;
  }

  /// Cari kecocokan kategori API untuk chip beranda ("Roti & Kue", "Makanan", "Olahan Dapur", "Minuman").
  static KategoriInfo? cariUntukChipBeranda(
    List<KategoriInfo> daftar,
    String chipNama,
  ) {
    final chip = chipNama.trim().toLowerCase();
    if (chip == 'semua') return null;

    // 1. Cek kecocokan nama persis terlebih dahulu
    for (final k in daftar) {
      if (k.nama.toLowerCase() == chip) return k;
    }

    // 2. Cocokkan ke kategori bertipe 'dimakan' atau 'olahan_dapur' sesuai pengelompokan chip beranda
    final cocok = daftar.where((k) {
      if (k.tipe != 'dimakan' && k.tipe != 'olahan_dapur') return false;
      final n = k.nama.toLowerCase();
      if (chip == 'roti & kue') {
        return n.contains('roti') || n.contains('kue') || n.contains('pastry');
      }
      if (chip == 'makanan') {
        return n.contains('makan') || n.contains('santap') || n.contains('siap');
      }
      if (chip == 'olahan dapur' || chip == 'bahan dapur') {
        return n.contains('olahan') ||
            n.contains('dapur') ||
            n.contains('bahan');
      }
      if (chip == 'minuman') {
        return n.contains('minum') ||
            n.contains('kopi') ||
            n.contains('jus') ||
            n.contains('teh');
      }
      return n.contains(chip);
    }).toList();

    for (final k in cocok) {
      if (k.peringatanSensitif) return k;
    }
    return cocok.isNotEmpty ? cocok.first : null;
  }

  /// Ambil emoji untuk chip beranda dari data API, dengan fallback bila API belum dimuat / kosong.
  static String emojiUntukChipBeranda(
    List<KategoriInfo> daftar,
    String chipNama,
    String fallback,
  ) {
    final info = cariUntukChipBeranda(daftar, chipNama);
    final ikon = info?.icon;
    if (ikon != null && ikon.isNotEmpty) return ikon;
    return fallback;
  }
}
