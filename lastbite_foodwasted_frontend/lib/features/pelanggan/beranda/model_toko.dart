import 'model_bahan.dart';

class TokoGroup {
  final int? idMitra;
  final String nama;
  final String inisial;
  final String? foto;
  final String jarak;
  final String waktu;
  final String alamat;
  final String rating;
  final double ratingNilai;
  final int jumlahUlasan;
  final List<BahanItem> items;

  const TokoGroup({
    this.idMitra,
    required this.nama,
    required this.inisial,
    this.foto,
    required this.jarak,
    required this.waktu,
    required this.alamat,
    required this.rating,
    this.ratingNilai = 0.0,
    this.jumlahUlasan = 0,
    required this.items,
  });

  bool get adaPenilaian => jumlahUlasan > 0;

  String get ratingLabel =>
      adaPenilaian ? ratingNilai.toStringAsFixed(1) : 'Belum ada penilaian';

  int get jumlahPaket => items.length;

  int get jumlahTersedia => items.where((e) => e.badge != 'Habis').length;

  static List<TokoGroup> kelompokkan(List<BahanItem> semua) {
    final peta = <String, List<BahanItem>>{};
    for (final it in semua) {
      final kunci = it.penjual.trim().isEmpty ? 'Toko' : it.penjual.trim();
      (peta[kunci] ??= []).add(it);
    }

    return peta.entries.map((e) {
      final p = e.value.first;
      final sumberRating = e.value.firstWhere(
        (x) => x.jumlahUlasan > 0,
        orElse: () => p,
      );
      final jumlahUlasan = sumberRating.jumlahUlasan;
      final ratingNilai = jumlahUlasan > 0 ? sumberRating.ratingToko : 0.0;

      final idMitra = e.value
          .map((x) => x.idMitra)
          .firstWhere((id) => id != null && id > 0, orElse: () => p.idMitra);
      final foto = e.value
          .map((x) => x.fotoToko)
          .firstWhere((f) => f != null && f.isNotEmpty, orElse: () => p.fotoToko);

      return TokoGroup(
        idMitra: idMitra,
        nama: e.key,
        inisial: p.inisial,
        foto: foto,
        jarak: p.jarak,
        waktu: p.waktu,
        alamat: p.alamat,
        rating: jumlahUlasan > 0
            ? ratingNilai.toStringAsFixed(1)
            : 'Belum ada penilaian',
        ratingNilai: ratingNilai,
        jumlahUlasan: jumlahUlasan,
        items: e.value,
      );
    }).toList();
  }
}