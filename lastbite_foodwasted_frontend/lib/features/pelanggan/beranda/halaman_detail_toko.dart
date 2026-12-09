import 'package:flutter/material.dart';
import '../../../core/tema/tema_lb.dart';
import 'api_service.dart';
import 'halaman_penilaian_toko.dart';
import 'model_toko.dart';
import 'widgets/pratinjau_sertifikat_halal.dart';

/// Halaman Detail Toko (ala Rincian Toko Shopee) yang sederhana dan bersih.
class HalamanDetailToko extends StatefulWidget {
  final TokoGroup toko;

  const HalamanDetailToko({super.key, required this.toko});

  @override
  State<HalamanDetailToko> createState() => _HalamanDetailTokoState();
}

class _HalamanDetailTokoState extends State<HalamanDetailToko> {
  bool _memuat = true;
  String? _error;
  Map<String, dynamic>? _detail;

  @override
  void initState() {
    super.initState();
    _muatDetail();
  }

  Future<void> _muatDetail() async {
    final idMitra = widget.toko.idMitra;
    if (idMitra == null || idMitra <= 0) {
      setState(() {
        _memuat = false;
        _error = 'Identitas toko tidak tersedia.';
      });
      return;
    }

    setState(() {
      _memuat = true;
      _error = null;
    });

    try {
      final data = await ApiService.getDetailToko(idMitra);
      if (!mounted) return;
      setState(() {
        _detail = data;
        _memuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _memuat = false;
      });
    }
  }

  void _bukaPenilaian() {
    final idMitra =
        (_detail?['id_mitra'] as num?)?.toInt() ?? widget.toko.idMitra;
    if (idMitra == null || idMitra <= 0) return;

    final nama = (_detail?['nama_usaha'] ?? widget.toko.nama).toString();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanPenilaianToko(
          idMitra: idMitra,
          namaToko: nama,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LbColors.offWhite,
      appBar: AppBar(
        backgroundColor: LbColors.offWhite,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: LbColors.forest),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Detail Toko',
          style: LbText.heading(16, weight: FontWeight.w700),
        ),
      ),
      body: _buildBody(),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: LbColors.forest,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'Lihat semua produk',
                style: LbText.heading(
                  14.5,
                  weight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_memuat) {
      return const Center(
        child: CircularProgressIndicator(color: LbColors.sageDeep),
      );
    }

    if (_error != null && _detail == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.store_mall_directory_outlined,
                  size: 44, color: LbColors.textGrey),
              const SizedBox(height: 10),
              Text(_error!,
                  textAlign: TextAlign.center, style: LbText.body(13.5)),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _muatDetail,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final d = _detail ?? const <String, dynamic>{};
    final namaToko = (d['nama_usaha'] ?? widget.toko.nama).toString();
    final inisial = (d['inisial'] ?? widget.toko.inisial).toString();
    final jumlahProduk =
        (d['jumlah_produk'] as num?)?.toInt() ?? widget.toko.jumlahPaket;
    final jumlahPenilaian = (d['jumlah_penilaian'] as num?)?.toInt() ?? 0;
    final rataRata = (d['rata_rata_penilaian'] as num?)?.toDouble() ?? 0.0;
    final deskripsi = (d['deskripsi'] ?? '').toString().trim();
    final sertifikatAda = d['sertifikat_halal_ada'] == true;
    final sertifikatTipe = (d['sertifikat_halal_tipe'] ?? 'gambar').toString();
    final sertifikatUrl = (d['sertifikat_halal_url'] ?? '').toString();

    final teksPenilaian = jumlahPenilaian > 0
        ? '${rataRata.toStringAsFixed(1)} dari 5 ($jumlahPenilaian Penilaian)'
        : 'Belum ada penilaian';

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        children: [
          // Kartu atas: avatar + nama toko
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: LbColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: LbColors.sageLight,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    inisial,
                    style: LbText.heading(20, weight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    namaToko,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: LbText.heading(16, weight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Kartu daftar baris informasi
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: LbColors.border),
            ),
            child: Column(
              children: [
                _barisInfo(
                  icon: Icons.star_border_rounded,
                  label: 'Penilaian',
                  onTap: _bukaPenilaian,
                  kanan: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          teksPenilaian,
                          textAlign: TextAlign.right,
                          style: LbText.body(
                            13,
                            weight: FontWeight.w700,
                            color: jumlahPenilaian > 0
                                ? LbColors.sageDeep
                                : LbColors.textGrey,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.chevron_right_rounded,
                          size: 20, color: LbColors.textGrey),
                    ],
                  ),
                ),
                const Divider(height: 1, color: LbColors.border),
                _barisInfo(
                  icon: Icons.storefront_outlined,
                  label: 'Produk',
                  kanan: Text(
                    '$jumlahProduk',
                    textAlign: TextAlign.right,
                    style: LbText.body(
                      13.5,
                      weight: FontWeight.w700,
                      color: LbColors.forest,
                    ),
                  ),
                ),
                const Divider(height: 1, color: LbColors.border),
                _barisInfo(
                  icon: Icons.info_outline_rounded,
                  label: 'Keterangan',
                  alignTop: true,
                  kanan: Text(
                    deskripsi.isNotEmpty ? deskripsi : '-',
                    textAlign: TextAlign.right,
                    style: LbText.body(
                      13,
                      color: deskripsi.isNotEmpty
                          ? LbColors.forest
                          : LbColors.textGrey,
                      height: 1.4,
                    ),
                  ),
                ),
                const Divider(height: 1, color: LbColors.border),
                _barisInfo(
                  icon: Icons.verified_user_outlined,
                  label: 'Sertifikat Halal',
                  kanan: Align(
                    alignment: Alignment.centerRight,
                    child: PratinjauSertifikatHalal(
                      ada: sertifikatAda,
                      tipe: sertifikatTipe,
                      url: sertifikatUrl,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _barisInfo({
    required IconData icon,
    required String label,
    required Widget kanan,
    VoidCallback? onTap,
    bool alignTop = false,
  }) {
    final isi = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      child: Row(
        crossAxisAlignment:
            alignTop ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: LbColors.forest),
          const SizedBox(width: 12),
          Text(
            label,
            style: LbText.body(13.5,
                weight: FontWeight.w600, color: LbColors.forest),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: kanan,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return isi;
    return InkWell(
      onTap: onTap,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: isi,
    );
  }
}
