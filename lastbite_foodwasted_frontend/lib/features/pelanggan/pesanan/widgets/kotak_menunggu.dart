import 'package:flutter/material.dart';
import '../../../../core/tema/tema_lb.dart';
import '../../../../core/widgets/hitung_mundur_pesanan.dart';

/// Status: Menunggu Konfirmasi Toko atau Sedang Disiapkan.
class KotakMenunggu extends StatelessWidget {
  final Map p;
  final VoidCallback? onWaktuHabis;

  const KotakMenunggu({
    super.key,
    required this.p,
    this.onWaktuHabis,
  });

  @override
  Widget build(BuildContext context) {
    final statusRaw = '${p['status'] ?? ''}'.toLowerCase();
    final sedangDisiapkan = statusRaw == 'diproses' ||
        '${p['status_enum'] ?? ''}' == 'IN_PREPARATION';

    final estMin = p['estimasi_menit'] ?? 20;
    final batasIso = sedangDisiapkan
        ? p['batas_siap']?.toString()
        : p['batas_respons']?.toString();
    final waktuServer = p['waktu_server']?.toString();

    String? batasSiapJam;
    if (sedangDisiapkan && batasIso != null) {
      final dt = DateTime.tryParse(batasIso)?.toLocal();
      if (dt != null) {
        batasSiapJam =
            '${dt.hour.toString().padLeft(2, '0')}.${dt.minute.toString().padLeft(2, '0')} WIB';
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: sedangDisiapkan ? const Color(0xFFFFF8EC) : const Color(0xFFF1F6E6),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: (sedangDisiapkan ? LbColors.peach : LbColors.sage)
              .withValues(alpha: 0.4),
        ),
      ),
      child: Column(children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: sedangDisiapkan ? LbColors.peachLight : LbColors.sageLight,
            shape: BoxShape.circle,
          ),
          child: Icon(
            sedangDisiapkan
                ? Icons.soup_kitchen_rounded
                : Icons.hourglass_bottom_rounded,
            color: sedangDisiapkan ? LbColors.peachDeep : LbColors.sageDeep,
            size: 30,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          sedangDisiapkan
              ? 'Pesanan Sedang Disiapkan Toko'
              : 'Menunggu Konfirmasi Toko',
          textAlign: TextAlign.center,
          style: LbText.heading(16, weight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          sedangDisiapkan
              ? 'Toko sedang mengemas paket kejutanmu. QR pengambilan aktif setelah toko menandai siap.'
              : 'Menunggu toko menerima pesananmu. Jika tidak direspons dalam batas waktu, dana otomatis dikembalikan.',
          textAlign: TextAlign.center,
          style: LbText.body(12.5, height: 1.45),
        ),
        const SizedBox(height: 12),
        if (batasIso != null && batasIso.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 16,
                  color: sedangDisiapkan ? LbColors.peachDeep : LbColors.sageDeep,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: HitungMundurPesanan(
                    batasIso: batasIso,
                    waktuServerIso: waktuServer,
                    awalan: sedangDisiapkan
                        ? (batasSiapJam != null
                            ? 'Siap sebelum $batasSiapJam, sisa '
                            : 'Sedang disiapkan, sisa ')
                        : 'Menunggu konfirmasi toko, sisa ',
                    teksHabis: 'Batas waktu habis, memuat ulang status...',
                    onHabis: onWaktuHabis,
                    style: LbText.body(12, weight: FontWeight.w800),
                    warnaNormal: LbColors.forest,
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.schedule_rounded,
                  size: 16, color: LbColors.sageDeep),
              const SizedBox(width: 6),
              Text(
                'Estimasi siap: ± $estMin mnt',
                style: LbText.body(12,
                    weight: FontWeight.w800, color: LbColors.forest),
              ),
            ]),
          ),
      ]),
    );
  }
}
