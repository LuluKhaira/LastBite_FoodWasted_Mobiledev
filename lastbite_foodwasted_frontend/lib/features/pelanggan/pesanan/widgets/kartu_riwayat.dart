import 'package:flutter/material.dart';
import '../../../../core/tema/tema_lb.dart';
import '../../beranda/widgets/gambar_jaringan.dart';
import '../../peta/model_rute_pesanan.dart';
import '../pesanan_model.dart' show lbRp;

/// Kartu pesanan di tab "Riwayat".
class KartuRiwayat extends StatelessWidget {
  final Map<String, dynamic> p;
  final VoidCallback onNota;
  final VoidCallback onNilai;

  const KartuRiwayat({
    super.key,
    required this.p,
    required this.onNota,
    required this.onNilai,
  });

  @override
  Widget build(BuildContext context) {
    final statusStr = '${p['status']}'.toLowerCase();
    final alasanBatal = (p['alasan_batal'] ?? '').toString().trim();
    final sumberBatal = (p['sumber_batal'] ?? '').toString().toLowerCase();
    final statusLabelApi = (p['status_label'] ?? '').toString().trim();
    final selesai = statusStr == 'selesai' || statusStr == 'completed';
    final tidakDiambil =
        statusStr == 'tidak_diambil' || statusStr == 'expired_not_picked_up';
    final dibatalkan = statusStr == 'dibatalkan' ||
        statusStr == 'ditolak' ||
        statusStr == 'cancelled';
    final ditolakMitra = statusStr == 'ditolak' ||
        (dibatalkan &&
            (sumberBatal == 'mitra' ||
                alasanBatal.toLowerCase().contains('ditolak')));
    final kedaluwarsaSistem = dibatalkan &&
        !ditolakMitra &&
        (sumberBatal == 'sistem' ||
            '${p['status_bayar'] ?? ''}' == 'kedaluwarsa' ||
            statusLabelApi == 'Kedaluwarsa');
    final label = selesai
        ? (p['baru'] == true ? 'Baru Selesai' : 'Selesai')
        : (ditolakMitra
            ? 'Ditolak Mitra'
            : (kedaluwarsaSistem
                ? 'Kedaluwarsa'
                : (dibatalkan
                    ? 'Dibatalkan'
                    : (tidakDiambil ? 'Hangus' : 'Gagal'))));
    final metode = (p['metode'] ?? 'QRIS').toString().toUpperCase();
    final totalInt = (p['total'] as num?)?.toInt() ?? 0;
    final statusBayar = (p['status_bayar'] ?? '').toString().toLowerCase();
    final refundStatus = (p['refund_status'] ?? '').toString().toLowerCase();
    final tampilInfoRefund = dibatalkan &&
        totalInt > 0 &&
        (statusBayar == 'lunas' ||
            statusBayar == 'refund' ||
            refundStatus == 'berhasil' ||
            refundStatus == 'menunggu' ||
            refundStatus == 'sedang_diproses' ||
            refundStatus == 'gagal_manual');
    final pesanRefund = () {
      final ketAlasan = alasanBatal.isNotEmpty ? ' ($alasanBatal)' : '';
      if (refundStatus == 'gagal_manual') {
        return 'Dana ${lbRp(totalInt)} akan dikembalikan manual oleh tim LastBite (metode $metode tidak mendukung refund otomatis)$ketAlasan.';
      }
      if (statusBayar == 'refund' || refundStatus == 'berhasil') {
        return 'Dana ${lbRp(totalInt)} berhasil dikembalikan penuh$ketAlasan.';
      }
      return 'Pengembalian dana ${lbRp(totalInt)} sedang diproses via $metode$ketAlasan.';
    }();
    final alasanTakBisaBatal = () {
      final dariApi = (p['alasan_tidak_bisa_batal'] ?? '').toString().trim();
      if (dariApi.isNotEmpty) return dariApi;
      if (selesai) {
        return 'Pesanan tidak bisa dibatalkan karena sudah diambil.';
      }
      if (ditolakMitra) {
        return 'Pesanan sudah ditolak mitra. Pengembalian dana diproses otomatis.';
      }
      if (tidakDiambil) {
        return 'Pesanan sudah hangus karena melewati batas pengambilan. Dana tidak dikembalikan.';
      }
      if (dibatalkan) {
        return 'Pesanan ini sudah dibatalkan sebelumnya.';
      }
      return 'Pesanan tidak dapat dibatalkan.';
    }();
    final ruteInfo = DataRutePesanan.fromOrderMap(p);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 64,
              height: 64,
              child: LbNetImage(
                  url: '${p['gambar'] ?? ''}',
                  fallbackIcon: Icons.fastfood_rounded),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text('${p['tanggal']}, ${p['jam']} WIB',
                        style: LbText.body(12, weight: FontWeight.w700))),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: selesai
                        ? LbColors.sageLight
                        : const Color(0xFFFBE3DE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    label,
                    style: LbText.body(11,
                        weight: FontWeight.w800,
                        color: selesai
                            ? LbColors.sageDeep
                            : const Color(0xFFD64933)),
                  ),
                ),
              ]),
              const SizedBox(height: 2),
              Text('${p['penjual']}',
                  style: LbText.heading(15.5, weight: FontWeight.w700)),
              Text('${p['qty']}x ${p['produk']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LbText.body(12.5)),
            ]),
          ),
        ]),
        // Info refund & alasan
        if (tampilInfoRefund) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0ED),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFF2C4BC)),
            ),
            child: Row(children: [
              const Icon(Icons.replay_circle_filled_rounded,
                  size: 18, color: Color(0xFFD64933)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  pesanRefund,
                  style: LbText.body(11.5,
                      weight: FontWeight.w700, color: const Color(0xFF9A2B1A)),
                ),
              ),
            ]),
          ),
        ] else if ((ditolakMitra || tidakDiambil || dibatalkan) &&
            alasanBatal.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F7F5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: LbColors.border),
            ),
            child: Row(children: [
              const Icon(Icons.info_outline_rounded,
                  size: 16, color: LbColors.textGrey),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  alasanBatal,
                  style: LbText.body(11.5, color: LbColors.textGrey),
                ),
              ),
            ]),
          ),
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.block_rounded,
                size: 14, color: LbColors.textGrey),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                alasanTakBisaBatal,
                style: LbText.body(11.5, color: LbColors.textGrey),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Icon(Icons.directions_off_outlined,
                size: 15, color: LbColors.textGrey),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Petunjuk Arah nonaktif • ${ruteInfo.alasanTidakBisaRute}',
                style: LbText.body(11.5, color: LbColors.textGrey),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Total & tombol aksi
        Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Total Pembayaran',
                  style: LbText.body(11, color: LbColors.textGrey)),
              Text(
                '${lbRp(p['total'] as int)} ($metode)',
                style: LbText.heading(16,
                    weight: FontWeight.w700,
                    color: selesai ? LbColors.sageDeep : LbColors.forest),
              ),
            ]),
          ),
          if (selesai) ...[
            GestureDetector(
              onTap: onNota,
              child: Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: LbColors.sageLight,
                  borderRadius: BorderRadius.circular(14),
                  border:
                      Border.all(color: LbColors.sage.withValues(alpha: 0.4)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.receipt_long_rounded,
                      size: 16, color: LbColors.forest),
                  const SizedBox(width: 4),
                  Text('Nota',
                      style: LbText.heading(12,
                          weight: FontWeight.w700, color: LbColors.forest)),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            if (p['rating'] == null)
              GestureDetector(
                onTap: onNilai,
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: LbColors.sageDeep,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.star_rounded,
                        color: Colors.white, size: 17),
                    const SizedBox(width: 4),
                    Text('Beri Nilai',
                        style: LbText.heading(12,
                            weight: FontWeight.w600, color: Colors.white)),
                  ]),
                ),
              )
            else
              Row(children: [
                const Icon(Icons.star_rounded,
                    color: Color(0xFFF2A93B), size: 18),
                const SizedBox(width: 3),
                Text('${p['rating']}',
                    style: LbText.body(13, weight: FontWeight.w800)),
              ]),
          ],
        ]),
      ]),
    );
  }
}
