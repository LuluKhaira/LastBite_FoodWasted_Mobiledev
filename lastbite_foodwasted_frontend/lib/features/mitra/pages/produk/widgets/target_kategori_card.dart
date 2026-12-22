import 'package:flutter/material.dart';
import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';
import 'package:lastbite_foodwasted_mobiledev/features/mitra/pages/produk/models/surplus_draft.dart';
import 'base_card.dart';
import 'warna_lokal.dart';

/// Kategori yang bisa dipilih mitra. [ikon] adalah emoji yang diatur admin
/// di halaman Kategori Produk.
class KategoriPilihan {
  final String nama;
  final String? ikon;
  final bool olahanDapur;
  const KategoriPilihan(this.nama, {this.ikon, this.olahanDapur = false});
}

// Dipakai hanya jika daftar kategori dari server belum tersedia.
const _kategoriBawaan = [
  KategoriPilihan('Roti & Pastry', ikon: '🥐'),
  KategoriPilihan('Roti Tawar', ikon: '🍞'),
  KategoriPilihan('Siap Santap', ikon: '🍱'),
  KategoriPilihan('Sayur & Buah', ikon: '🥬'),
  KategoriPilihan('Olahan Dapur', ikon: '🍲', olahanDapur: true),
];

// Keterangan singkat per kategori (tidak diatur admin).
const _subKategori = {
  'Roti & Pastry': 'Croissant, kue, bakery',
  'Roti Tawar': 'Loaf & gandum',
  'Siap Santap': 'Bento, lauk hangat',
  'Sayur & Buah': 'Surplus segar',
};

const _ikonCadangan = '🍽️';

/// Emoji dari admin. Kosong, atau berupa nama ikon Material lama
/// (mis. "bakery_dining"), diganti ikon cadangan.
String _emoji(String? ikon) {
  final teks = (ikon ?? '').trim();
  if (teks.isEmpty || RegExp(r'^[a-z0-9_]+$').hasMatch(teks)) {
    return _ikonCadangan;
  }
  return teks;
}

class TargetKategoriCard extends StatelessWidget {
  final TargetSurplus target;
  final String? kategori;
  final ValueChanged<TargetSurplus> onTargetChanged;
  final ValueChanged<String> onKategoriChanged;

  /// Daftar kategori aktif dari server (lengkap dengan ikon dari admin).
  /// Jika null atau kosong, dipakai daftar bawaan.
  final List<KategoriPilihan>? daftarKategori;

  const TargetKategoriCard({
    super.key,
    required this.target,
    required this.kategori,
    required this.onTargetChanged,
    required this.onKategoriChanged,
    this.daftarKategori,
  });

  @override
  Widget build(BuildContext context) {
    final isManusia = target == TargetSurplus.manusia;

    final semua = (daftarKategori == null || daftarKategori!.isEmpty)
        ? _kategoriBawaan
        : daftarKategori!;
    var daftarManusia = semua.where((k) => !k.olahanDapur).toList();
    if (daftarManusia.isEmpty) {
      daftarManusia = _kategoriBawaan.where((k) => !k.olahanDapur).toList();
    }
    final ikonOlahan = _emoji(
      semua.where((k) => k.olahanDapur).firstOrNull?.ikon ?? '🍲',
    );

    return BaseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('KATEGORI UTAMA', style: AppColors.heading(fontSize: 12, color: WarnaLokal.textSoft)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: WarnaLokal.accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('Langkah 1', style: AppColors.body(fontSize: 11, fontWeight: FontWeight.w700, color: WarnaLokal.accent)),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Toggle Kategori Utama: Konsumsi Manusia vs Olahan Dapur
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: WarnaLokal.mint, borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => onTargetChanged(TargetSurplus.manusia),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isManusia ? Colors.white : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: isManusia
                            ? [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : [],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.restaurant,
                            size: 16,
                            color: isManusia ? WarnaLokal.primaryDark : WarnaLokal.textSoft,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Konsumsi Manusia',
                            style: AppColors.body(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isManusia ? WarnaLokal.textDark : WarnaLokal.textSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => onTargetChanged(TargetSurplus.olahanDapur),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: !isManusia ? WarnaLokal.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(ikonOlahan, style: const TextStyle(fontSize: 15, height: 1.1)),
                          const SizedBox(width: 6),
                          Text(
                            'Olahan Dapur',
                            style: AppColors.body(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: !isManusia ? Colors.white : WarnaLokal.textSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (isManusia) ...[
            const SizedBox(height: 16),
            Text('PILIH KATEGORI PAKET', style: AppColors.body(fontSize: 11, fontWeight: FontWeight.w700, color: WarnaLokal.textSoft)),
            const SizedBox(height: 12),

            // Grid Kategori Konsumsi Manusia (2 kolom)
            LayoutBuilder(
              builder: (context, constraints) {
                const double spacing = 10.0;
                final double itemWidth = (constraints.maxWidth - spacing) / 2;

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: daftarManusia.asMap().entries.map((entry) {
                    final int index = entry.key;
                    final KategoriPilihan k = entry.value;
                    final bool dipilih = kategori == k.nama;

                    final bool isLastOddItem =
                        (index == daftarManusia.length - 1) && (daftarManusia.length % 2 != 0);
                    final double currentWidth = isLastOddItem ? constraints.maxWidth : itemWidth;

                    return GestureDetector(
                      onTap: () => onKategoriChanged(k.nama),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: currentWidth,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: dipilih ? WarnaLokal.mintDeep : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: dipilih ? WarnaLokal.primary : WarnaLokal.border,
                            width: dipilih ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_emoji(k.ikon), style: const TextStyle(fontSize: 20, height: 1.1)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    k.nama,
                                    style: AppColors.body(fontSize: 12, fontWeight: FontWeight.w700, color: WarnaLokal.textDark),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (_subKategori[k.nama] != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      _subKategori[k.nama]!,
                                      style: AppColors.body(fontSize: 10, color: WarnaLokal.textSoft),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ] else ...[
            // Untuk Olahan Dapur tidak perlu pilih sub-kategori paket; langsung bebas Olahan Dapur
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: WarnaLokal.mintDeep,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: WarnaLokal.primary, width: 1.2),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ikonOlahan, style: const TextStyle(fontSize: 22, height: 1.1)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Olahan Dapur (Bebas)',
                          style: AppColors.body(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: WarnaLokal.textDark,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Bebas unggah aneka olahan atau bahan sisa dapur (saus, selai, adonan, bumbu, atau sisa produksi aman) tanpa perlu pilih sub-kategori.',
                          style: AppColors.body(
                            fontSize: 11,
                            color: WarnaLokal.textSoft,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}