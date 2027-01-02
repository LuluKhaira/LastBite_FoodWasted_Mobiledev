import 'package:flutter/material.dart';
import '../../../../core/config/api_config.dart';
import '../../../../core/tema/tema_lb.dart';
import '../../peta/model_rute_pesanan.dart';
import 'kotak_belum_bayar.dart';
import 'kotak_menunggu.dart';
import 'langkah_status.dart';
import 'qr_pengambilan.dart';
import 'tombol_lembut.dart';

/// Kartu pesanan di tab "Aktif".
class KartuPesananAktif extends StatelessWidget {
  final Map<String, dynamic> p;
  final VoidCallback onMaps;
  final VoidCallback onHubungi;
  final VoidCallback onBayar;
  final VoidCallback onCek;
  final VoidCallback onBatal;
  final ValueChanged<String> onDisalin;
  final VoidCallback? onWaktuHabis;
  final VoidCallback? onDetail;
  final bool sedangBerbagiLokasi;
  final VoidCallback? onToggleBerbagiLokasi;

  const KartuPesananAktif({
    super.key,
    required this.p,
    required this.onMaps,
    required this.onHubungi,
    required this.onBayar,
    required this.onCek,
    required this.onBatal,
    required this.onDisalin,
    this.onWaktuHabis,
    this.onDetail,
    this.sedangBerbagiLokasi = false,
    this.onToggleBerbagiLokasi,
  });

  @override
  Widget build(BuildContext context) {
    final statusStr = '${p['status']}'.toLowerCase();
    final siap = statusStr == 'siap' || statusStr == 'ready_for_pickup';
    final diproses = statusStr == 'diproses' ||
        '${p['status_enum'] ?? ''}' == 'IN_PREPARATION';
    final belumBayar =
        p['status_bayar'] != 'lunas' && (p['total'] as int? ?? 0) > 0;
    final menungguKonfirmasi = !siap && !diproses && !belumBayar;
    final bolehBatal = (p['boleh_batal'] is bool)
        ? p['boleh_batal'] as bool
        : menungguKonfirmasi;
    final alasanTakBisaBatal = () {
      final dariApi = (p['alasan_tidak_bisa_batal'] ?? '').toString().trim();
      if (dariApi.isNotEmpty) return dariApi;
      if (diproses) {
        return 'Pesanan tidak bisa dibatalkan karena sedang disiapkan mitra.';
      }
      if (siap) {
        return 'Pesanan tidak bisa dibatalkan karena sudah siap diambil.';
      }
      if (belumBayar) {
        return 'Pesanan belum dibayar. Selesaikan pembayaran atau tunggu hingga kedaluwarsa otomatis.';
      }
      return 'Pesanan tidak dapat dibatalkan pada status saat ini.';
    }();
    final step = siap ? 1 : 0;
    final ruteInfo = DataRutePesanan.fromOrderMap(p);
    final bolehRute = ruteInfo.bolehBukaRute;

    return GestureDetector(
      onTap: onDetail,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 14,
              offset: const Offset(0, 5),
            )
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Builder(builder: (_) {
              final fotoToko = ApiConfig.resolveImageUrl(
                p['foto_toko'] ?? p['foto_profil'],
              );
              Widget fallbackBox() => const Icon(
                    Icons.bakery_dining_rounded,
                    color: LbColors.sageDeep,
                    size: 26,
                  );
              return Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: LbColors.sageLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: fotoToko.isEmpty
                      ? fallbackBox()
                      : Image.network(
                          fotoToko,
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => fallbackBox(),
                        ),
                ),
              );
            }),
            const SizedBox(width: 12),
            Expanded(
              child:
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${p['penjual']}',
                    style: LbText.heading(16, weight: FontWeight.w700)),
                Text('${p['qty']}x ${p['produk']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LbText.body(13)),
                Text('Kode: #${p['kode']}',
                    style: LbText.body(11.5,
                        weight: FontWeight.w800, color: LbColors.sageDeep)),
              ]),
            ),
            if (onDetail != null)
              const Icon(Icons.chevron_right_rounded, color: LbColors.textGrey),
          ]),
          const SizedBox(height: 16),
          LangkahStatus(step: step),
          const SizedBox(height: 16),
          if (belumBayar)
            KotakBelumBayar(p: p, onBayar: onBayar, onCek: onCek)
          else if (siap) ...[
            QrPengambilan(
              p: p,
              onDisalin: onDisalin,
              onWaktuHabis: onWaktuHabis,
            ),
            const SizedBox(height: 12),
            _indikatorBerbagiLokasi(),
          ] else
            KotakMenunggu(p: p, onWaktuHabis: onWaktuHabis),
          const SizedBox(height: 16),
          Row(children: [
            const Icon(Icons.location_on_outlined,
                size: 20, color: LbColors.sageDeep),
            const SizedBox(width: 6),
            Text('Lokasi Pengambilan',
                style: LbText.heading(14, weight: FontWeight.w700)),
          ]),
          const SizedBox(height: 4),
          Text('${p['alamat'] ?? '-'}', style: LbText.body(12.5, height: 1.4)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: TombolLembut(
                    icon: Icons.directions_walk_rounded,
                    label: 'Petunjuk Arah',
                    onTap: bolehRute ? onMaps : null)),
            const SizedBox(width: 10),
            Expanded(
                child: TombolLembut(
                    icon: Icons.chat_outlined,
                    label: 'Hubungi Toko',
                    onTap: onHubungi,
                    kuat: true)),
          ]),
          if (!bolehRute) ...[
            const SizedBox(height: 6),
            Text(
              ruteInfo.alasanTidakBisaRute,
              style: LbText.body(11.5, color: LbColors.textGrey),
            ),
          ],
          // Tombol Batalkan: hanya aktif saat status Menunggu Konfirmasi
          const SizedBox(height: 14),
          if (bolehBatal) ...[
            GestureDetector(
              onTap: onBatal,
              child: Container(
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4F2),
                  border: Border.all(color: const Color(0xFFF2C4BC)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.cancel_outlined,
                      size: 18, color: Color(0xFFD64933)),
                  const SizedBox(width: 6),
                  Text(
                    'Batalkan Pesanan',
                    style: LbText.heading(13.5,
                        weight: FontWeight.w600, color: const Color(0xFFD64933)),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                'Pembatalan & pengembalian dana penuh tersedia sebelum pesanan diterima toko',
                textAlign: TextAlign.center,
                style: LbText.body(11, color: LbColors.textGrey),
              ),
            ),
          ] else ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F7F5),
                border: Border.all(color: LbColors.border),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      size: 16, color: LbColors.textGrey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      alasanTakBisaBatal,
                      style: LbText.body(11.5, color: LbColors.textGrey),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _indikatorBerbagiLokasi() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: sedangBerbagiLokasi
            ? const Color(0xFFE7F4DC)
            : const Color(0xFFF5F4EF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: sedangBerbagiLokasi
              ? LbColors.sageDeep.withValues(alpha: 0.4)
              : LbColors.border,
        ),
      ),
      child: Row(
        children: [
          Icon(
            sedangBerbagiLokasi
                ? Icons.share_location_rounded
                : Icons.location_off_outlined,
            size: 18,
            color: sedangBerbagiLokasi ? LbColors.sageDeep : LbColors.textGrey,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              sedangBerbagiLokasi
                  ? 'Lokasimu dibagikan ke toko'
                  : 'Berbagi lokasi ke toko tidak aktif',
              style: LbText.body(
                12,
                weight: FontWeight.w700,
                color: sedangBerbagiLokasi ? LbColors.forest : LbColors.textGrey,
              ),
            ),
          ),
          if (onToggleBerbagiLokasi != null)
            TextButton(
              onPressed: onToggleBerbagiLokasi,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                sedangBerbagiLokasi ? 'Hentikan' : 'Bagikan',
                style: LbText.heading(
                  12,
                  weight: FontWeight.w700,
                  color: sedangBerbagiLokasi
                      ? const Color(0xFFD64933)
                      : LbColors.sageDeep,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
