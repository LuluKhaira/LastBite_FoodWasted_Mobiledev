import 'package:flutter/material.dart';
import '../../../../core/tema/tema_lb.dart';
import 'kartu_nilai.dart';

/// Bagian bintang 1-5, keterangan, dan tag cepat ("Porsi Melimpah", dst).
class KartuBintangNilai extends StatelessWidget {
  final int bintang;
  final ValueChanged<int> onBintang;
  final Set<String> tag;
  final ValueChanged<String> onTag;

  const KartuBintangNilai({
    super.key,
    required this.bintang,
    required this.onBintang,
    required this.tag,
    required this.onTag,
  });

  static const daftarTag = [
    'Makanan Masih Hangat & Enak',
    'Porsi Melimpah',
    'Pelayanan Ramah',
    'Sangat Higienis',
  ];

  static const _label = [
    'Ketuk bintang untuk menilai',
    'Sangat buruk',
    'Kurang puas',
    'Cukup baik',
    'Puas!',
    'Luar biasa!',
  ];

  @override
  Widget build(BuildContext context) {
    return KartuNilai(
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  'Bagaimana kualitas\nmakananmu?',
                  style: LbText.heading(16,
                      weight: FontWeight.w700,
                      color: LbColors.forest,
                      height: 1.25),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'Bantu toko berkembang',
                  textAlign: TextAlign.right,
                  style: LbText.body(12, color: LbColors.textGrey),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                GestureDetector(
                  onTap: () => onBintang(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Icon(
                      Icons.star_rounded,
                      size: 38,
                      color: i <= bintang
                          ? const Color(0xFFF2A93B)
                          : const Color(0xFFE0DDD5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _label[bintang],
            textAlign: TextAlign.center,
            style: LbText.body(13,
                color: bintang > 0 ? LbColors.forest : LbColors.textGrey,
                weight: bintang > 0 ? FontWeight.w600 : FontWeight.w500),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final t in daftarTag) _chip(t)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String t) {
    final pilih = tag.contains(t);
    return GestureDetector(
      onTap: () => onTag(t),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: pilih ? const Color(0xFFEFF6E4) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: pilih ? LbColors.sageDeep : const Color(0xFFE5E3DA),
            width: 1.1,
          ),
        ),
        child: Text(
          t,
          style: LbText.body(12.5,
              weight: FontWeight.w600,
              color: pilih ? LbColors.sageDeep : LbColors.forest),
        ),
      ),
    );
  }
}
