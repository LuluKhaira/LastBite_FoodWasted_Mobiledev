import 'package:latlong2/latlong.dart';

import '../../../core/config/api_config.dart';
import '../beranda/model_bahan.dart';
import '../beranda/model_toko.dart';

class ProdukPetaItem {
  final int id;
  final String nama;
  final String deskripsi;
  final String kategori;
  final String tipe;
  final String gambar;
  final int harga;
  final int hargaAsli;
  final int stok;
  final int kuota;
  final String satuan;
  final String waktu;
  final String batasAmbil;
  final bool cepatHabis;
  final double rating;
  final String skemaHarga;
  final Map<String, dynamic> rawJson;

  const ProdukPetaItem({
    required this.id,
    required this.nama,
    required this.deskripsi,
    required this.kategori,
    required this.tipe,
    required this.gambar,
    required this.harga,
    required this.hargaAsli,
    required this.stok,
    required this.kuota,
    required this.satuan,
    required this.waktu,
    required this.batasAmbil,
    required this.cepatHabis,
    required this.rating,
    required this.skemaHarga,
    required this.rawJson,
  });

  bool get isSedekah => skemaHarga == 'sedekah' || harga == 0;

  bool get adaDiskon => hargaAsli > harga && hargaAsli > 0;

  int get diskonPersen =>
      adaDiskon ? (((hargaAsli - harga) / hargaAsli) * 100).round() : 0;

  factory ProdukPetaItem.fromJson(Map<String, dynamic> json) {
    final harga = (json['harga'] as num?)?.toInt() ?? 0;
    final rawSatuan = (json['satuan'] ?? '/paket').toString().trim();
    final satuan = (rawSatuan.isEmpty ||
            rawSatuan.toLowerCase() == '/kg' ||
            rawSatuan.toLowerCase() == 'kg' ||
            rawSatuan.toLowerCase() == '/karung' ||
            rawSatuan.toLowerCase() == 'karung')
        ? '/paket'
        : rawSatuan;

    return ProdukPetaItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nama: (json['nama'] ?? 'Paket Surplus').toString(),
      deskripsi: (json['deskripsi'] ?? '').toString(),
      kategori: (json['kategori'] ?? 'Umum').toString(),
      tipe: (json['tipe'] ?? 'dimakan').toString(),
      gambar: (json['gambar'] ?? json['image_url'] ?? '').toString(),
      harga: harga,
      hargaAsli: (json['harga_asli'] as num?)?.toInt() ?? 0,
      stok: (json['stok'] as num?)?.toInt() ?? 0,
      kuota: (json['kuota'] as num?)?.toInt() ?? 0,
      satuan: satuan,
      waktu: (json['waktu'] ?? '-').toString(),
      batasAmbil: (json['batas_ambil'] ?? 'Ambil hari ini').toString(),
      cepatHabis: json['cepat_habis'] == true,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      skemaHarga: (json['skema_harga'] ?? (harga == 0 ? 'sedekah' : 'diskon')).toString(),
      rawJson: json,
    );
  }

  BahanItem toBahanItem({
    required String namaToko,
    required String inisialToko,
    String? fotoToko,
    required String alamatToko,
    required double jarakKm,
  }) {
    return BahanItem.fromJson({
      ...rawJson,
      'penjual': rawJson['penjual'] ?? namaToko,
      'inisial': rawJson['inisial'] ?? inisialToko,
      'foto_toko': rawJson['foto_toko'] ?? fotoToko,
      'alamat': rawJson['alamat'] ?? alamatToko,
      'jarak_km': rawJson['jarak_km'] ?? jarakKm,
    });
  }
}

class TokoPeta {
  final int idMitra;
  final String namaUsaha;
  final String inisial;
  final String? fotoProfil;
  final String alamat;
  final double latitude;
  final double longitude;
  final double jarakKm;
  final int jarakMeter;
  final int estimasiJalanMenit;
  final double rating;
  final int jumlahUlasan;
  final int jumlahProdukAktif;
  final int totalStok;
  final bool cepatHabis;
  final ProdukPetaItem? produkUnggulan;
  final List<ProdukPetaItem> produkAktif;

  const TokoPeta({
    required this.idMitra,
    required this.namaUsaha,
    required this.inisial,
    this.fotoProfil,
    required this.alamat,
    required this.latitude,
    required this.longitude,
    required this.jarakKm,
    required this.jarakMeter,
    required this.estimasiJalanMenit,
    required this.rating,
    this.jumlahUlasan = 0,
    required this.jumlahProdukAktif,
    required this.totalStok,
    required this.cepatHabis,
    required this.produkUnggulan,
    required this.produkAktif,
  });

  LatLng get latLng => LatLng(latitude, longitude);

  factory TokoPeta.fromJson(Map<String, dynamic> json) {
    final listRaw = (json['produk_aktif'] as List?) ?? const [];
    final produkList = listRaw
        .map((e) => ProdukPetaItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    final unggulanRaw = json['produk_unggulan'];
    final unggulan = unggulanRaw is Map
        ? ProdukPetaItem.fromJson(Map<String, dynamic>.from(unggulanRaw))
        : (produkList.isNotEmpty ? produkList.first : null);

    final rawFoto = ApiConfig.resolveImageUrl(json['foto_profil'] ?? json['foto_toko']);

    return TokoPeta(
      idMitra: (json['id_mitra'] as num?)?.toInt() ?? 0,
      namaUsaha: (json['nama_usaha'] ?? 'Toko Mitra').toString(),
      inisial: (json['inisial'] ?? 'T').toString(),
      fotoProfil: rawFoto.isNotEmpty ? rawFoto : null,
      alamat: (json['alamat'] ?? '').toString(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      jarakKm: (json['jarak_km'] as num?)?.toDouble() ?? 0.0,
      jarakMeter: (json['jarak_meter'] as num?)?.toInt() ?? 0,
      estimasiJalanMenit: (json['estimasi_jalan_menit'] as num?)?.toInt() ?? 1,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      jumlahUlasan: (json['jumlah_ulasan'] as num?)?.toInt() ?? 0,
      jumlahProdukAktif:
          (json['jumlah_produk_aktif'] as num?)?.toInt() ?? produkList.length,
      totalStok: (json['total_stok'] as num?)?.toInt() ?? 0,
      cepatHabis: json['cepat_habis'] == true,
      produkUnggulan: unggulan,
      produkAktif: produkList,
    );
  }

  TokoPeta copyWithDistance(int newMeter, int newWalkMin) {
    return TokoPeta(
      idMitra: idMitra,
      namaUsaha: namaUsaha,
      inisial: inisial,
      fotoProfil: fotoProfil,
      alamat: alamat,
      latitude: latitude,
      longitude: longitude,
      jarakKm: double.parse((newMeter / 1000.0).toStringAsFixed(2)),
      jarakMeter: newMeter,
      estimasiJalanMenit: newWalkMin,
      rating: rating,
      jumlahUlasan: jumlahUlasan,
      jumlahProdukAktif: jumlahProdukAktif,
      totalStok: totalStok,
      cepatHabis: cepatHabis,
      produkUnggulan: produkUnggulan,
      produkAktif: produkAktif,
    );
  }

  List<BahanItem> toBahanItems() => produkAktif
      .map(
        (p) => p.toBahanItem(
          namaToko: namaUsaha,
          inisialToko: inisial,
          fotoToko: fotoProfil,
          alamatToko: alamat,
          jarakKm: jarakKm,
        ),
      )
      .toList();

  TokoGroup toTokoGroup() {
    final items = toBahanItems();
    final jarakLabel = jarakMeter < 1000
        ? '$jarakMeter m'
        : '${jarakKm.toStringAsFixed(1).replaceAll('.', ',')} km';
    return TokoGroup(
      idMitra: idMitra,
      nama: namaUsaha,
      inisial: inisial,
      foto: fotoProfil,
      jarak: jarakLabel,
      waktu: produkUnggulan?.waktu ?? '-',
      alamat: alamat,
      rating: jumlahUlasan > 0
          ? rating.toStringAsFixed(1)
          : 'Belum ada penilaian',
      ratingNilai: jumlahUlasan > 0 ? rating : 0.0,
      jumlahUlasan: jumlahUlasan,
      items: items,
    );
  }
}
