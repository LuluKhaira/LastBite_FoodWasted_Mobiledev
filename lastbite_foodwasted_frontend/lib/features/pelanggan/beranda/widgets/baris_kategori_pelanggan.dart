import 'package:flutter/material.dart';
import '../../../../core/komponen/animasi_lb.dart';
import '../../../../core/tema/tema_lb.dart';
import '../model_kategori.dart';

class KategoriItemData {
  final String nama;
  final String labelTampilan;
  final String emoji;
  final Color bgIconInactive;

  const KategoriItemData({
    required this.nama,
    required this.labelTampilan,
    required this.emoji,
    required this.bgIconInactive,
  });
}

/// Baris pemilih kategori squircle pada beranda pelanggan.
/// Daftar kategori dan emoji terhubung langsung ke database melalui API (`/api/kategori`).
class BarisKategoriPelanggan extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelected;
  final List<KategoriInfo> kategoriApi;

  const BarisKategoriPelanggan({
    super.key,
    required this.selected,
    required this.onSelected,
    this.kategoriApi = const [],
  });

  static const List<Color> _paletLatarIkon = [
    Color(0xFFFEF3E2),
    Color(0xFFFDF0ED),
    Color(0xFFEBF7EE),
    Color(0xFFE8F7F8),
    Color(0xFFF3E8FF),
  ];

  static const List<KategoriItemData> _cadangan = [
    KategoriItemData(
      nama: 'Roti & Pastry',
      labelTampilan: 'Roti & Pastry',
      emoji: '🥐',
      bgIconInactive: Color(0xFFFEF3E2),
    ),
    KategoriItemData(
      nama: 'Roti Tawar',
      labelTampilan: 'Roti Tawar',
      emoji: '🍞',
      bgIconInactive: Color(0xFFFDF0ED),
    ),
    KategoriItemData(
      nama: 'Siap Santap',
      labelTampilan: 'Siap Santap',
      emoji: '🍱',
      bgIconInactive: Color(0xFFEBF7EE),
    ),
    KategoriItemData(
      nama: 'Sayur & Buah',
      labelTampilan: 'Sayur & Buah',
      emoji: '🥬',
      bgIconInactive: Color(0xFFE8F7F8),
    ),
    KategoriItemData(
      nama: 'Olahan Dapur',
      labelTampilan: 'Olahan Dapur',
      emoji: '🧺',
      bgIconInactive: Color(0xFFF3E8FF),
    ),
  ];

  List<KategoriItemData> _bangunDaftar() {
    final hasil = <KategoriItemData>[
      const KategoriItemData(
        nama: 'Semua',
        labelTampilan: 'Semua',
        emoji: '🥗',
        bgIconInactive: Color(0xFFE8F5E9),
      ),
    ];

    final dariDb = kategoriApi
        .where((k) => k.tipe == 'dimakan' || k.tipe == 'olahan_dapur')
        .toList();
    if (dariDb.isEmpty) {
      hasil.addAll(_cadangan);
      return hasil;
    }

    final sudahAda = <String>{'semua'};
    var idx = 0;
    for (final k in dariDb) {
      final kunci = k.nama.trim().toLowerCase();
      if (kunci.isEmpty || sudahAda.contains(kunci)) continue;
      sudahAda.add(kunci);

      hasil.add(KategoriItemData(
        nama: k.nama,
        labelTampilan: k.nama,
        emoji: k.icon ?? '🍽️',
        bgIconInactive: _paletLatarIkon[idx % _paletLatarIkon.length],
      ));
      idx++;
    }
    return hasil;
  }

  @override
  Widget build(BuildContext context) {
    final daftar = _bangunDaftar();

    return LayoutBuilder(
      builder: (context, constraints) {
        const jarak = 8.0;
        const paddingH = 14.0;
        final ruangTersedia = constraints.maxWidth - (paddingH * 2);
        final lebarIdeal =
            (ruangTersedia - jarak * (daftar.length - 1)) / daftar.length;
        final lebarKartu = lebarIdeal > 78.0 ? lebarIdeal : 78.0;

        return SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: paddingH, vertical: 2),
            itemCount: daftar.length,
            separatorBuilder: (_, _) => const SizedBox(width: jarak),
            itemBuilder: (context, i) {
              final k = daftar[i];
              final isSelected =
                  selected.trim().toLowerCase() == k.nama.trim().toLowerCase();

              return SizedBox(
                width: lebarKartu,
                child: LbTekan(
                  onTap: () => onSelected(k.nama),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: isSelected
                          ? const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFF5CB82C),
                                Color(0xFF388E3C),
                              ],
                            )
                          : null,
                      color: isSelected ? null : Colors.white,
                      border: Border.all(
                        color: isSelected
                            ? Colors.transparent
                            : const Color(0xFFF1EFEA),
                        width: 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isSelected
                              ? const Color(0xFF388E3C).withValues(alpha: 0.35)
                              : Colors.black.withValues(alpha: 0.04),
                          blurRadius: isSelected ? 10 : 8,
                          offset: isSelected
                              ? const Offset(0, 4)
                              : const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFD4EAB8)
                                : k.bgIconInactive,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Text(
                            k.emoji,
                            style: const TextStyle(fontSize: 21),
                          ),
                        ),
                        const SizedBox(height: 5),
                        SizedBox(
                          height: 26,
                          child: Center(
                            child: Text(
                              k.labelTampilan,
                              textAlign: TextAlign.center,
                              style: LbText.heading(
                                10.5,
                                weight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: isSelected
                                    ? Colors.white
                                    : const Color(0xFF2D3748),
                                height: 1.15,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
