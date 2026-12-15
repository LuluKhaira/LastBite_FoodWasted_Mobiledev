import 'package:flutter/material.dart';
import '../../../core/config/api_config.dart';
import '../../../core/tema/tema_lb.dart';
import '../beranda/api_service.dart';
import '../beranda/beranda_widgets.dart';
import '../pesanan/halaman_beri_nilai.dart';
import '../pesanan/pesanan_model.dart';
import 'profil_widgets.dart';

// ============================================================
// ULASAN & PENILAIAN TOKO
// Menampilkan tab "Belum Dinilai" (GET /api/ulasan/menunggu)
// dan tab "Penilaian Saya" (GET /api/ulasan/saya).
// ============================================================
class UlasanScreen extends StatefulWidget {
  const UlasanScreen({super.key});

  @override
  State<UlasanScreen> createState() => _UlasanScreenState();
}

class _UlasanScreenState extends State<UlasanScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  List<Pesanan> _belum = [];
  List<Map<String, dynamic>> _sudah = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _muat();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _muat({bool senyap = false}) async {
    if (!senyap) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final hasil = await Future.wait([
        ApiService.getUlasanMenunggu(),
        ApiService.getUlasanSaya(),
      ]);
      if (!mounted) return;
      setState(() {
        _belum = hasil[0].map(Pesanan.fromJson).toList();
        _sudah = hasil[1];
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_belum.isEmpty && _sudah.isEmpty) _error = pkPesanError(e);
      });
      if (senyap) pkSnack(context, pkPesanError(e));
    }
  }

  Future<void> _nilai(Pesanan p) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => HalamanBeriNilai.dariPesanan(p)),
    );
    if (ok == true && mounted) {
      _muat(senyap: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LbColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: LbColors.forest),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: Text(
          'Ulasan & Penilaian Toko',
          style: LbText.heading(17, weight: FontWeight.w700, color: LbColors.forest),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(46),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Color(0xFFEBE9E1)),
              ),
            ),
            child: TabBar(
              controller: _tabCtrl,
              labelColor: LbColors.forest,
              unselectedLabelColor: const Color(0xFF6E766E),
              indicatorColor: const Color(0xFF2F5D34),
              indicatorWeight: 2.5,
              indicatorSize: TabBarIndicatorSize.tab,
              labelStyle: LbText.heading(13.5, weight: FontWeight.w700),
              unselectedLabelStyle: LbText.heading(13.5, weight: FontWeight.w500),
              tabs: [
                Tab(
                  text: _belum.isEmpty
                      ? 'Belum Dinilai'
                      : 'Belum Dinilai (${_belum.length})',
                ),
                Tab(
                  text: _sudah.isEmpty
                      ? 'Penilaian Saya'
                      : 'Penilaian Saya (${_sudah.length})',
                ),
              ],
            ),
          ),
        ),
      ),
      body: _isi(),
    );
  }

  Widget _isi() {
    if (_loading) {
      return const Center(
        child: SizedBox(
          width: 30,
          height: 30,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: LbColors.sageDeep,
          ),
        ),
      );
    }
    if (_error != null) return PkError(pesan: _error!, onRetry: _muat);

    return TabBarView(
      controller: _tabCtrl,
      children: [
        _tabDaftar(
          kosongJudul: 'Belum ada pesanan untuk dinilai',
          kosongSub:
              'Setelah pesanan selesai diambil, kamu bisa memberi penilaian untuk toko di sini.',
          jumlah: _belum.length,
          itemBuilder: (i) => _kartuMenunggu(_belum[i]),
        ),
        _tabDaftar(
          kosongJudul: 'Belum ada ulasan terkirim',
          kosongSub:
              'Ulasan yang sudah kamu kirim akan tampil di sini sebagai riwayat penilaianmu.',
          jumlah: _sudah.length,
          itemBuilder: (i) => _kartuUlasan(_sudah[i]),
        ),
      ],
    );
  }

  Widget _tabDaftar({
    required String kosongJudul,
    required String kosongSub,
    required int jumlah,
    required Widget Function(int index) itemBuilder,
  }) {
    return RefreshIndicator(
      color: LbColors.sageDeep,
      onRefresh: () => _muat(senyap: true),
      child: jumlah == 0
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(16, 28, 16, 28),
              children: [_kosong(kosongJudul, kosongSub)],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              itemCount: jumlah,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => itemBuilder(i),
            ),
    );
  }

  Widget _kosong(String judul, String sub) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAE8E0)),
      ),
      child: Column(
        children: [
          const Icon(Icons.star_border_rounded,
              size: 42, color: LbColors.sageDeep),
          const SizedBox(height: 10),
          Text(judul, style: LbText.heading(15, weight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            sub,
            textAlign: TextAlign.center,
            style: LbText.body(12.5, height: 1.4, color: LbColors.textGrey),
          ),
        ],
      ),
    );
  }

  Widget _kartuMenunggu(Pesanan p) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAE8E0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.storefront_outlined,
                  size: 18, color: LbColors.forest),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  p.penjual,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LbText.heading(15,
                      weight: FontWeight.w700, color: LbColors.forest),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 58,
                  height: 58,
                  child: LbNetImage(url: p.gambar),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${p.qty}x ${p.produk}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: LbText.heading(13.5,
                          weight: FontWeight.w600, color: LbColors.forest),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      p.waktuLengkap.isNotEmpty
                          ? p.waktuLengkap
                          : 'Pesanan selesai diambil',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LbText.body(12, color: LbColors.textGrey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton(
              onPressed: () => _nilai(p),
              style: ElevatedButton.styleFrom(
                backgroundColor: LbColors.sage,
                foregroundColor: const Color(0xFF1F3B1F),
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Beri Nilai',
                style: LbText.heading(13,
                    weight: FontWeight.w700, color: const Color(0xFF1F3B1F)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuUlasan(Map<String, dynamic> u) {
    final r = (u['rating'] as num?)?.toInt() ?? 0;
    final komentar = (u['komentar'] ?? '').toString().trim();
    final foto = ApiConfig.resolveImageUrl(u['foto']);
    final gambarProduk = ApiConfig.resolveImageUrl(u['gambar_produk']);
    final tampilNama = u['tampilkan_nama'] == true;
    final tags = (u['tag'] is List)
        ? List<String>.from((u['tag'] as List).map((e) => e.toString()))
        : const <String>[];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAE8E0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.storefront_outlined,
                  size: 18, color: LbColors.forest),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  '${u['nama_toko'] ?? '-'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LbText.heading(14.5,
                      weight: FontWeight.w700, color: LbColors.forest),
                ),
              ),
              if ('${u['tanggal'] ?? ''}'.isNotEmpty)
                Text(
                  '${u['tanggal']}',
                  style: LbText.body(11.5, color: LbColors.textGrey),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: LbNetImage(url: gambarProduk),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${u['qty'] ?? 1}x ${u['nama_produk'] ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LbText.heading(13.5,
                          weight: FontWeight.w600, color: LbColors.forest),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: List.generate(
                        5,
                        (i) => Icon(
                          i < r
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 18,
                          color: i < r
                              ? const Color(0xFFF2A93B)
                              : const Color(0xFFD5D1C7),
                        ),
                      ),
                    ),
                    if (tags.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final t in tags)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: LbColors.offWhite,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: const Color(0xFFE5E3DA)),
                              ),
                              child: Text(t,
                                  style: LbText.body(11,
                                      weight: FontWeight.w600,
                                      color: LbColors.forest)),
                            ),
                        ],
                      ),
                    ],
                    if (komentar.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(komentar,
                          style: LbText.body(12.5,
                              color: LbColors.forest, height: 1.4)),
                    ],
                    if (foto.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 72,
                          height: 72,
                          child: LbNetImage(url: foto),
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      tampilNama
                          ? 'Nama ditampilkan (${u['nama_pembeli'] ?? ''})'
                          : 'Nama disamarkan (${u['nama_pembeli'] ?? ''})',
                      style: LbText.body(11, color: LbColors.textGrey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
