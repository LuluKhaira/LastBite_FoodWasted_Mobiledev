import 'package:flutter/material.dart';
import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';
import 'package:lastbite_foodwasted_mobiledev/services/api_service.dart';
import 'widgets/daftar_notifikasi_card.dart';
import 'widgets/profil_ui.dart';

class _Opsi {
  final String kunci;
  final String judul;
  final String sub;
  final IconData ikon;

  const _Opsi(this.kunci, this.judul, this.sub, this.ikon);
}

class NotifikasiPengaturanScreen extends StatefulWidget {
  final String? phoneNumber;

  const NotifikasiPengaturanScreen({super.key, this.phoneNumber});

  @override
  State<NotifikasiPengaturanScreen> createState() =>
      _NotifikasiPengaturanScreenState();
}

class _NotifikasiPengaturanScreenState
    extends State<NotifikasiPengaturanScreen> {
  int _tab = 0; // 0 = Pesan & Peringatan, 1 = Pengaturan
  bool _memuat = false;
  String? _error;
  List<Map<String, dynamic>> _daftar = const [];

  final Map<String, bool> _nilai = {
    'pesanan_baru': true,
    'pesanan_diambil': true,
    'pesanan_batal': true,
    'stok_menipis': true,
    'produk_tayang': true,
    'jam_tutup': false,
  };

  static const _aktivitas = [
    _Opsi('pesanan_baru', 'Pesanan baru masuk',
        'Beri tahu saat ada pembeli memesan', Icons.shopping_bag_outlined),
    _Opsi('pesanan_diambil', 'Pesanan sudah diambil',
        'Konfirmasi saat pembeli selesai mengambil', Icons.task_alt_rounded),
    _Opsi('pesanan_batal', 'Pesanan dibatalkan',
        'Beri tahu jika pembeli membatalkan', Icons.cancel_outlined),
  ];

  static const _pengingat = [
    _Opsi('stok_menipis', 'Stok hampir habis',
        'Pengingat saat sisa stok produk menipis', Icons.inventory_2_outlined),
    _Opsi('produk_tayang', 'Produk mulai tayang',
        'Saat produk terjadwal sudah tayang', Icons.event_available_outlined),
    _Opsi('jam_tutup', 'Pengingat jam tutup',
        '30 menit sebelum toko tutup', Icons.access_time_rounded),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.phoneNumber != null && widget.phoneNumber!.trim().isNotEmpty) {
      _muatNotifikasi();
    } else {
      _tab = 1;
    }
  }

  Future<void> _muatNotifikasi() async {
    final phone = widget.phoneNumber;
    if (phone == null || phone.trim().isEmpty) return;

    setState(() {
      _memuat = true;
      _error = null;
    });

    try {
      final hasil = await ApiService.getNotifikasiMitraDetail(phone);
      if (!mounted) return;
      final peng = hasil['pengaturan'];
      setState(() {
        _daftar = List<Map<String, dynamic>>.from(hasil['data'] ?? const []);
        if (peng is Map) {
          for (final entry in peng.entries) {
            final k = '${entry.key}';
            if (_nilai.containsKey(k)) {
              _nilai[k] = entry.value == true || entry.value == 1;
            }
          }
        }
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

  Future<void> _tandaiSemuaDibaca() async {
    final phone = widget.phoneNumber;
    if (phone == null || phone.trim().isEmpty) return;

    setState(() {
      _daftar = _daftar
          .map((e) => {...e, 'sudah_dibaca': true})
          .toList(growable: false);
    });
    await ApiService.tandaiNotifikasiMitraDibaca(phone);
  }

  Future<void> _bukaDetailItem(Map<String, dynamic> item) async {
    final phone = widget.phoneNumber;
    final id = (item['id'] as num?)?.toInt();

    if (phone != null && id != null && item['sudah_dibaca'] != true) {
      setState(() {
        _daftar = _daftar
            .map((e) => e['id'] == id ? {...e, 'sudah_dibaca': true} : e)
            .toList(growable: false);
      });
      await ApiService.tandaiSatuNotifikasiMitraDibaca(phone, id);
    }

    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text((item['judul'] ?? 'Notifikasi').toString()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text((item['pesan'] ?? '').toString()),
            if ((item['tanggal'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                '${item['tanggal']} · ${item['jam'] ?? ''}',
                style: AppColors.body(fontSize: 11.5, color: ProfilUI.textSoft),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _hapusItem(Map<String, dynamic> item) async {
    final phone = widget.phoneNumber;
    final id = (item['id'] as num?)?.toInt();
    if (phone == null || id == null) return;

    final cadangan = List<Map<String, dynamic>>.from(_daftar);
    setState(() {
      _daftar = _daftar.where((e) => e['id'] != id).toList(growable: false);
    });

    try {
      await ApiService.hapusNotifikasiMitra(phone, id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _daftar = cadangan);
      profilSnack(context, 'Gagal menghapus notifikasi.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final punyaPhone =
        widget.phoneNumber != null && widget.phoneNumber!.trim().isNotEmpty;
    final adaBelumDibaca = _daftar.any((e) => e['sudah_dibaca'] != true);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Notifikasi', style: AppColors.heading(fontSize: 17)),
        actions: [
          if (_tab == 0 && punyaPhone && adaBelumDibaca)
            TextButton(
              onPressed: _tandaiSemuaDibaca,
              child: Text(
                'Tandai semua dibaca',
                style: AppColors.body(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.zaitun,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          if (punyaPhone)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: _buildTabSwitch(),
            ),
          Expanded(
            child: (_tab == 0 && punyaPhone)
                ? DaftarNotifikasiPanel(
                    memuat: _memuat,
                    error: _error,
                    daftar: _daftar,
                    onRefresh: _muatNotifikasi,
                    onTapItem: _bukaDetailItem,
                    onDismissItem: _hapusItem,
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _seksi('Aktivitas toko', _aktivitas),
                        const SizedBox(height: 20),
                        _seksi('Pengingat', _pengingat),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabSwitch() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ProfilUI.border),
      ),
      child: Row(
        children: [
          _tabItem(0, 'Pesan & Peringatan'),
          _tabItem(1, 'Pengaturan'),
        ],
      ),
    );
  }

  Widget _tabItem(int idx, String label) {
    final aktif = _tab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: aktif ? AppColors.hijauMuda : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppColors.heading(
              fontSize: 13,
              color: aktif ? AppColors.textDark : ProfilUI.textSoft,
            ),
          ),
        ),
      ),
    );
  }

  Widget _seksi(String judul, List<_Opsi> items) {
    final rows = <Widget>[];
    for (int i = 0; i < items.length; i++) {
      rows.add(_baris(items[i]));
      if (i < items.length - 1) {
        rows.add(const Divider(
          height: 1,
          thickness: 1,
          indent: 66,
          endIndent: 16,
          color: AppColors.bg,
        ));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfilSectionLabel(judul),
        ProfilCard(
          padding: EdgeInsets.zero,
          child: Column(children: rows),
        ),
      ],
    );
  }

  Widget _baris(_Opsi o) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: AppColors.hijauMuda,
              shape: BoxShape.circle,
            ),
            child: Icon(o.ikon, size: 19, color: AppColors.textDark),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  o.judul,
                  style: AppColors.body(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  o.sub,
                  style: AppColors.body(
                    fontSize: 11.5,
                    color: ProfilUI.textSoft,
                  ),
                ),
              ],
            ),
          ),
          ProfilSwitch(
            value: _nilai[o.kunci] ?? false,
            onChanged: (v) => _ubahPengaturan(o.kunci, v),
          ),
        ],
      ),
    );
  }

  Future<void> _ubahPengaturan(String kunci, bool nilaiBaru) async {
    final lama = _nilai[kunci] ?? false;
    setState(() => _nilai[kunci] = nilaiBaru);

    final phone = widget.phoneNumber?.trim() ?? '';
    if (phone.isEmpty) return;

    final ok = await ApiService.simpanPengaturanNotifikasiMitra(phone, _nilai);
    if (!mounted || ok) return;

    setState(() => _nilai[kunci] = lama);
    profilSnack(context, 'Gagal menyimpan pengaturan notifikasi.', error: true);
  }
}
