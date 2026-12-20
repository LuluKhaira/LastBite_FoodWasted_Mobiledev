import 'package:latlong2/latlong.dart';
import '../pembayaran/model_hasil_pembayaran.dart';

/// Data pesanan yang dibutuhkan untuk membuka peta pengarah ke toko.
class DataRutePesanan {
  final String kode;
  final String namaToko;
  final String alamat;
  final double? latitude;
  final double? longitude;
  final String status;
  final String statusBayar;
  final int total;
  final String? batasAmbilIso;
  final String? waktuSelesaiProduk;

  const DataRutePesanan({
    required this.kode,
    required this.namaToko,
    required this.alamat,
    this.latitude,
    this.longitude,
    this.status = 'menunggu',
    this.statusBayar = 'lunas',
    this.total = 0,
    this.batasAmbilIso,
    this.waktuSelesaiProduk,
  });

  bool get punyaKoordinat =>
      latitude != null &&
      longitude != null &&
      latitude != 0.0 &&
      longitude != 0.0;

  LatLng? get tujuanLatLng =>
      punyaKoordinat ? LatLng(latitude!, longitude!) : null;

  /// Cek apakah pesanan masih valid untuk diambil (sudah lunas / gratis & belum selesai/batal/kedaluwarsa).
  bool get bolehBukaRute {
    final st = status.trim().toLowerCase();
    final sb = statusBayar.trim().toLowerCase();

    final statusAktif = st == 'menunggu' ||
        st == 'siap' ||
        st == 'waiting_preparation' ||
        st == 'ready_for_pickup';
    if (!statusAktif) return false;

    if (sb == 'kedaluwarsa' || sb == 'gagal' || sb == 'refund') return false;

    final sudahBayarAtauGratis = sb == 'lunas' || total <= 0;
    return sudahBayarAtauGratis;
  }

  /// Keterangan singkat jika tombol Petunjuk Arah dinonaktifkan.
  String get alasanTidakBisaRute {
    final st = status.trim().toLowerCase();
    final sb = statusBayar.trim().toLowerCase();

    if (st == 'selesai' || st == 'completed') {
      return 'Pesanan sudah selesai diambil';
    }
    if (st == 'tidak_diambil' || st == 'expired_not_picked_up' || sb == 'kedaluwarsa') {
      return 'Pesanan sudah kedaluwarsa';
    }
    if (st == 'dibatalkan' || st == 'ditolak' || st == 'cancelled') {
      return 'Pesanan telah dibatalkan';
    }
    if (sb != 'lunas' && total > 0) {
      return 'Selesaikan pembayaran dulu untuk membuka rute ke toko';
    }
    return 'Rute tidak tersedia untuk status pesanan ini';
  }

  /// Label batas waktu pengambilan yang mudah dibaca.
  String get batasAmbilLabel {
    final iso = batasAmbilIso?.trim() ?? '';
    if (iso.isNotEmpty) {
      final parsed = DateTime.tryParse(iso)?.toLocal();
      if (parsed != null) {
        final hh = parsed.hour.toString().padLeft(2, '0');
        final mm = parsed.minute.toString().padLeft(2, '0');
        return 'Ambil sebelum $hh.$mm WIB';
      }
    }
    final ws = waktuSelesaiProduk?.trim() ?? '';
    if (ws.isNotEmpty) {
      return 'Batas ambil toko ${ws.replaceAll(':', '.')} WIB';
    }
    return 'Sesuai jam operasional toko';
  }

  factory DataRutePesanan.fromOrderMap(Map<dynamic, dynamic> p) {
    final rawLat = p['lat'] ?? p['latitude'];
    final rawLng = p['lng'] ?? p['longitude'];
    double? toDouble(dynamic v) =>
        v is num ? v.toDouble() : double.tryParse('${v ?? ''}');

    return DataRutePesanan(
      kode: '${p['kode'] ?? '-'}',
      namaToko: '${p['penjual'] ?? p['nama_usaha'] ?? 'Toko Mitra'}',
      alamat: '${p['alamat'] ?? '-'}',
      latitude: toDouble(rawLat),
      longitude: toDouble(rawLng),
      status: '${p['status'] ?? 'menunggu'}',
      statusBayar: '${p['status_bayar'] ?? 'belum'}',
      total: (p['total'] as num?)?.toInt() ??
          int.tryParse('${p['total'] ?? 0}') ??
          0,
      batasAmbilIso: p['batas_ambil']?.toString(),
      waktuSelesaiProduk: p['waktu_selesai_produk']?.toString(),
    );
  }

  factory DataRutePesanan.fromHasilPembayaran(HasilPembayaranData d) {
    return DataRutePesanan(
      kode: d.kode,
      namaToko: d.namaToko ?? 'Toko Mitra',
      alamat: d.alamatToko ?? '-',
      latitude: d.lat,
      longitude: d.lng,
      status: d.status ?? 'menunggu',
      statusBayar: d.statusBayar ?? 'lunas',
      total: d.total,
      batasAmbilIso: d.batasAmbil,
      waktuSelesaiProduk: d.waktuSelesaiProduk,
    );
  }
}
