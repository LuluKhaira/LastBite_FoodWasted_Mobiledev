import 'package:flutter/material.dart';
import '../../../../../core/tema/tema_lb.dart';
import '../model_bahan.dart';
import '../model_toko.dart';
import 'gambar_jaringan.dart';

/// Kartu satu toko di beranda: info toko di atas, paket-paketnya
/// bisa digeser ke samping di bawahnya.
class KartuToko extends StatelessWidget {
  final TokoGroup toko;
  final VoidCallback? onTokoTap;
  final ValueChanged<BahanItem>? onItemTap;

  const KartuToko({
    super.key,
    required this.toko,
    this.onTokoTap,
    this.onItemTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LbColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---------- INFO TOKO ----------
          InkWell(
            onTap: onTokoTap,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 10, 0),
              child: Row(
                children: [
                  LbAvatarToko(
                    fotoUrl: toko.foto,
                    inisial: toko.inisial,
                    size: 44,
                    fontSize: 16,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          toko.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LbText.heading(14, weight: FontWeight.w600),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(
                              toko.adaPenilaian
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 15,
                              color: toko.adaPenilaian
                                  ? const Color(0xFFF5A623)
                                  : LbColors.textGrey,
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                toko.adaPenilaian
                                    ? '${toko.ratingLabel} (${toko.jumlahUlasan})'
                                    : 'Belum ada penilaian',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LbText.body(
                                  12,
                                  weight: toko.adaPenilaian
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: toko.adaPenilaian
                                      ? LbColors.forest
                                      : LbColors.textGrey,
                                ),
                              ),
                            ),
                            _titik(),
                            Text(
                              toko.jarak,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LbText.body(12),
                            ),
                            _titik(),
                            Flexible(
                              child: Text(
                                toko.waktu,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LbText.body(12),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: LbColors.sageLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${toko.jumlahPaket} paket',
                      style: LbText.body(11, weight: FontWeight.w700,
                          color: LbColors.forest),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      color: LbColors.textGrey),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // ---------- PAKET (geser ke samping) ----------
          SizedBox(
            height: 164,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: toko.items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => _ProdukMini(
                item: toko.items[i],
                onTap: onItemTap == null ? null : () => onItemTap!(toko.items[i]),
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
      ),
    );
  }

  Widget _titik() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Container(
          width: 3,
          height: 3,
          decoration: const BoxDecoration(
            color: LbColors.textGrey,
            shape: BoxShape.circle,
          ),
        ),
      );
}

class _ProdukMini extends StatelessWidget {
  final BahanItem item;
  final VoidCallback? onTap;

  const _ProdukMini({required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final habis = item.badge == 'Habis';

    return SizedBox(
      width: 124,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 124,
                height: 88,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _foto(item.gambar),
                    if (habis) Container(color: Colors.white.withValues(alpha: 0.6)),
                    Positioned(
                      left: 6,
                      bottom: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: habis
                              ? LbColors.textGrey
                              : (item.isSedekah
                                  ? const Color(0xFF059669)
                                  : LbColors.forest),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          item.isSedekah ? 'Sedekah' : item.badge,
                          style: LbText.body(10,
                              weight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.nama,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: LbText.body(12,
                  weight: FontWeight.w700, color: LbColors.forest, height: 1.25),
            ),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  item.isSedekah ? 'Gratis' : (item.gratis ? 'Gratis' : item.harga),
                  style: LbText.heading(12.5,
                      weight: FontWeight.w700,
                      color: item.isSedekah
                          ? const Color(0xFF059669)
                          : LbColors.peachDeep),
                ),
                if (item.hargaAsli != null) ...[
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      item.hargaAsli!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LbText.body(10.5).copyWith(
                          decoration: TextDecoration.lineThrough),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _foto(String url) {
    return LbNetImage(
      url: url,
      fallbackIcon: Icons.restaurant_rounded,
    );
  }
}