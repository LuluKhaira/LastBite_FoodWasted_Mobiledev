import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../beranda/api_service.dart';
import '../../../core/tema/tema_lb.dart';
import '../../../core/utils/image_upload_helper.dart';
import 'pesanan_model.dart';
import 'widgets/kartu_bintang_nilai.dart';
import 'widgets/kartu_catatan_ulasan.dart';
import 'widgets/kartu_foto_ulasan.dart';
import 'widgets/kartu_privasi_ulasan.dart';
import 'widgets/kartu_toko_nilai.dart';

/// Halaman "Beri Nilai" (satu layar penuh, menggantikan dialog lama).
/// Pop dengan hasil `true` kalau penilaian berhasil terkirim.
class HalamanBeriNilai extends StatefulWidget {
  final String kode;
  final String penjual;
  final String alamat;
  final String produk;
  final String gambar;
  final int qty;
  final int hargaSatuan;
  final int hargaAsliSatuan;

  const HalamanBeriNilai({
    super.key,
    required this.kode,
    required this.penjual,
    required this.alamat,
    required this.produk,
    required this.gambar,
    required this.qty,
    required this.hargaSatuan,
    required this.hargaAsliSatuan,
  });

  /// Untuk data mentah dari API (dipakai di halaman Pesanan -> tab Riwayat).
  factory HalamanBeriNilai.dariMap(Map p) {
    int i(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;
    return HalamanBeriNilai(
      kode: '${p['kode'] ?? ''}',
      penjual: '${p['penjual'] ?? ''}',
      alamat: '${p['alamat'] ?? ''}',
      produk: '${p['produk'] ?? ''}',
      gambar: '${p['gambar'] ?? ''}',
      qty: i(p['qty']) == 0 ? 1 : i(p['qty']),
      hargaSatuan: i(p['harga_satuan']),
      hargaAsliSatuan: i(p['harga_asli_satuan']),
    );
  }

  /// Untuk model [Pesanan] (dipakai di halaman Ulasan & Penilaian Resto).
  factory HalamanBeriNilai.dariPesanan(Pesanan p) => HalamanBeriNilai(
        kode: p.kode,
        penjual: p.penjual,
        alamat: p.alamat,
        produk: p.produk,
        gambar: p.gambar,
        qty: p.qty,
        hargaSatuan: p.hargaSatuan,
        hargaAsliSatuan: p.hargaAsliSatuan,
      );

  @override
  State<HalamanBeriNilai> createState() => _HalamanBeriNilaiState();
}

class _HalamanBeriNilaiState extends State<HalamanBeriNilai> {
  int _bintang = 0;
  final Set<String> _tag = {};
  final TextEditingController _ulasan = TextEditingController();
  final List<XFile> _foto = [];
  bool _tampilkanNama = false;
  bool _mengirim = false;

  @override
  void dispose() {
    _ulasan.dispose();
    super.dispose();
  }

  void _snack(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: LbColors.forest,
        content: Text(t, style: LbText.body(13, color: Colors.white)),
      ));
  }

  Future<void> _pilihFoto() async {
    if (_foto.length >= KartuFotoUlasan.maks) return;
    try {
      final x = await ImageUploadHelper.pickValidatedImage(
        source: ImageSource.gallery,
        onError: _snack,
      );
      if (x == null || !mounted) return;

      setState(() {
        _foto
          ..clear()
          ..add(x);
      });
    } catch (_) {
      _snack('Tidak bisa membuka galeri.');
    }
  }

  Future<void> _kirim() async {
    if (_mengirim) return;
    if (_bintang == 0) {
      _snack('Pilih bintang dulu ya.');
      return;
    }
    setState(() => _mengirim = true);
    try {
      final res = await ApiService.kirimUlasan(
        kodePesanan: widget.kode,
        rating: _bintang,
        komentar: _ulasan.text.trim(),
        tag: _tag.toList(),
        tampilkanNama: _tampilkanNama,
        foto: _foto.isNotEmpty ? _foto.first : null,
      );
      if (!mounted) return;
      final pesan = (res['message'] ?? 'Terima kasih! Penilaianmu berhasil disimpan.')
          .toString();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: LbColors.sageDeep,
          content: Text(pesan, style: LbText.body(13, color: Colors.white)),
        ));
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _mengirim = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFD32F2F),
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: LbText.body(13, color: Colors.white),
          ),
        ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LbColors.offWhite,
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                children: [
                  KartuTokoNilai(
                    penjual: widget.penjual,
                    alamat: widget.alamat,
                    produk: widget.produk,
                    gambar: widget.gambar,
                    qty: widget.qty,
                    hargaSatuan: widget.hargaSatuan,
                    hargaAsliSatuan: widget.hargaAsliSatuan,
                  ),
                  const SizedBox(height: 12),
                  KartuBintangNilai(
                    bintang: _bintang,
                    onBintang: (n) => setState(() => _bintang = n),
                    tag: _tag,
                    onTag: (t) => setState(
                        () => _tag.contains(t) ? _tag.remove(t) : _tag.add(t)),
                  ),
                  const SizedBox(height: 12),
                  KartuCatatanUlasan(controller: _ulasan),
                  const SizedBox(height: 12),
                  KartuFotoUlasan(
                    foto: _foto,
                    onTambah: _pilihFoto,
                    onHapus: (i) => setState(() => _foto.removeAt(i)),
                  ),
                  const SizedBox(height: 12),
                  KartuPrivasiUlasan(
                    tampilkanNama: _tampilkanNama,
                    onChanged: (v) => setState(() => _tampilkanNama = v),
                  ),
                ],
              ),
            ),
            _tombolKirim(),
          ],
        ),
      ),
    );
  }

  Widget _header() => Container(
        padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            bottom: BorderSide(color: Color(0xFFEAE8E0)),
          ),
        ),
        child: Row(
          children: [
            IconButton(
              onPressed: _mengirim ? null : () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded,
                  color: LbColors.forest),
            ),
            const SizedBox(width: 2),
            Expanded(
              child: Text('Beri Nilai',
                  style: LbText.heading(18,
                      weight: FontWeight.w700, color: LbColors.forest)),
            ),
            if (widget.kode.isNotEmpty)
              Text(
                '#${widget.kode}',
                style: LbText.body(12.5,
                    color: LbColors.textGrey, weight: FontWeight.w600),
              ),
          ],
        ),
      );

  Widget _tombolKirim() {
    final aktif = _bintang > 0 && !_mengirim;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEAE8E0))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _kirim,
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    aktif ? LbColors.sage : const Color(0xFFCDE09D),
                foregroundColor: const Color(0xFF1F3B1F),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _mengirim
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: LbColors.forest),
                    )
                  : Text(
                      'Kirim Penilaian',
                      style: LbText.heading(15,
                          weight: FontWeight.w700,
                          color: const Color(0xFF1F3B1F)),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.verified_user_outlined,
                  size: 14, color: LbColors.textGrey),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Ulasanmu membantu UMKM lokal Batam berkembang.',
                  textAlign: TextAlign.center,
                  style: LbText.body(11.5, color: LbColors.textGrey),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}