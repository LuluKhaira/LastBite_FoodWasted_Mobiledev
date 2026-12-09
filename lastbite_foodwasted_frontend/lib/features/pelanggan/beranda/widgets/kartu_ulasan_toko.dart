import 'package:flutter/material.dart';
import '../../../../core/tema/tema_lb.dart';
import 'gambar_jaringan.dart';
import 'pratinjau_sertifikat_halal.dart';

/// Satu kartu ulasan pelanggan pada halaman Penilaian Toko.
/// Baris produk sengaja tidak bisa ditekan (non-tappable) sesuai spesifikasi.
class KartuUlasanToko extends StatelessWidget {
  final Map<String, dynamic> ulasan;

  const KartuUlasanToko({super.key, required this.ulasan});

  @override
  Widget build(BuildContext context) {
    final namaPembeli = (ulasan['nama_pembeli'] ?? 'Pelanggan').toString();
    final inisial = (ulasan['inisial'] ?? '').toString().trim().isNotEmpty
        ? ulasan['inisial'].toString().trim()
        : (namaPembeli.isNotEmpty ? namaPembeli[0].toUpperCase() : 'P');
    final rating = (ulasan['rating'] as num?)?.toInt() ?? 0;
    final komentar = (ulasan['komentar'] ?? '').toString().trim();
    final fotoUlasan = (ulasan['foto'] ?? '').toString().trim();
    final namaProduk = (ulasan['nama_produk'] ?? '').toString().trim();
    final gambarProduk = (ulasan['gambar_produk'] ?? '').toString().trim();
    final tanggal = (ulasan['tanggal'] ?? '').toString().trim();
    final jam = (ulasan['jam'] ?? '').toString().trim();
    final balasanPenjual = (ulasan['balasan_penjual'] ?? '').toString().trim();

    final waktuText = [tanggal, jam].where((s) => s.isNotEmpty).join(' · ');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LbColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: LbColors.sageLight,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  inisial,
                  style: LbText.heading(13, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      namaPembeli,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LbText.heading(13.5, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: List.generate(5, (i) {
                        return Icon(
                          i < rating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 15,
                          color: const Color(0xFFF5A623),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (komentar.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              komentar,
              style: LbText.body(13.5, color: LbColors.forest, height: 1.45),
            ),
          ],
          if (fotoUlasan.isNotEmpty) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => bukaGambarPenuh(context, fotoUlasan),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 82,
                  height: 82,
                  child: LbNetImage(url: fotoUlasan, fit: BoxFit.cover),
                ),
              ),
            ),
          ],
          if (namaProduk.isNotEmpty) ...[
            const SizedBox(height: 10),
            // Baris produk tidak diberi onTap / aksi navigasi (non-tappable)
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: LbColors.offWhite,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: LbColors.border),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      width: 34,
                      height: 34,
                      child: LbNetImage(
                        url: gambarProduk,
                        fallbackIcon: Icons.inventory_2_outlined,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      namaProduk,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LbText.body(12.5, weight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (waktuText.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(waktuText, style: LbText.body(11.5)),
          ],
          if (balasanPenjual.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: LbColors.sageLight.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: RichText(
                text: TextSpan(
                  style: LbText.body(12.5, color: LbColors.forest, height: 1.4),
                  children: [
                    TextSpan(
                      text: 'Respon Penjual: ',
                      style: LbText.heading(
                        12.5,
                        weight: FontWeight.w700,
                        color: LbColors.sageDeep,
                      ),
                    ),
                    TextSpan(text: balasanPenjual),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
