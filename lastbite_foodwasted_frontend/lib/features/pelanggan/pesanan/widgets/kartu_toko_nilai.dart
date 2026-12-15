import 'package:flutter/material.dart';
import '../../../../core/tema/tema_lb.dart';
import '../../beranda/widgets/gambar_jaringan.dart';
import '../pesanan_model.dart';
import 'kartu_nilai.dart';

/// Bagian ringkasan toko, status selesai, & item pesanan pada halaman Beri Nilai.
class KartuTokoNilai extends StatelessWidget {
  final String penjual;
  final String alamat;
  final String produk;
  final String gambar;
  final int qty;
  final int hargaSatuan;
  final int hargaAsliSatuan;

  const KartuTokoNilai({
    super.key,
    required this.penjual,
    required this.alamat,
    required this.produk,
    required this.gambar,
    required this.qty,
    required this.hargaSatuan,
    required this.hargaAsliSatuan,
  });

  @override
  Widget build(BuildContext context) {
    final subtotal = hargaSatuan * qty;
    final asli = hargaAsliSatuan * qty;
    final hemat = (asli > subtotal && asli > 0)
        ? (((asli - subtotal) / asli) * 100).round()
        : 0;

    return KartuNilai(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.storefront_outlined,
                  size: 17, color: LbColors.forest),
              const SizedBox(width: 7),
              Expanded(
                child: RichText(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style: LbText.heading(14,
                        weight: FontWeight.w700, color: LbColors.forest),
                    children: [
                      TextSpan(text: penjual),
                      if (alamat.trim().isNotEmpty)
                        TextSpan(
                          text: ' • ${alamat.trim()}',
                          style: LbText.body(12.5, color: LbColors.textGrey),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F4DC),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: LbColors.sageDeep,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Selesai',
                      style: LbText.heading(11.5,
                          weight: FontWeight.w700, color: LbColors.sageDeep),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: Color(0xFFF1EFE8)),
          ),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 50,
                  height: 50,
                  child: LbNetImage(
                      url: gambar, fallbackIcon: Icons.fastfood_rounded),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${qty}x $produk',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LbText.heading(13.5,
                          weight: FontWeight.w600, color: LbColors.forest),
                    ),
                    if (hemat > 0) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFCE6D9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Hemat $hemat%',
                              style: LbText.heading(11,
                                  weight: FontWeight.w700,
                                  color: const Color(0xFFA9512A)),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              lbRp(asli),
                              overflow: TextOverflow.ellipsis,
                              style: LbText.body(11.5, color: LbColors.textGrey)
                                  .copyWith(
                                      decoration: TextDecoration.lineThrough),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                subtotal > 0 ? lbRp(subtotal) : 'Gratis',
                style: LbText.heading(14.5,
                    weight: FontWeight.w700, color: LbColors.forest),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
