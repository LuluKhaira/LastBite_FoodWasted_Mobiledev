import 'package:flutter/material.dart';
import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';
import 'package:lastbite_foodwasted_mobiledev/services/api_service.dart';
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
    'promo': false,
    'suara': true,
    'getar': true,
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

  static const _umum = [
    _Opsi('promo', 'Promo & tips mitra',
        'Info program dan tips meningkatkan penjualan', Icons.campaign_outlined),
    _Opsi('suara', 'Suara notifikasi', 'Bunyikan nada saat notifikasi masuk',
        Icons.volume_up_outlined),
    _Opsi('getar', 'Getar', 'Getarkan perangkat saat notifikasi masuk',
        Icons.vibration_rounded),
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
      final hasil = await ApiService.getNotifikasiMitra(phone);
      await ApiService.tandaiNotifikasiMitraDibaca(phone);
      if (!mounted) return;
      setState(() {
        _daftar = hasil;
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

  @override
  Widget build(BuildContext context) {
    final punyaPhone =
        widget.phoneNumber != null && widget.phoneNumber!.trim().isNotEmpty;

    return ProfilSubScaffold(
      title: 'Notifikasi',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (punyaPhone) ...[
            _buildTabSwitch(),
            const SizedBox(height: 16),
          ],
          if (_tab == 0 && punyaPhone)
            _buildDaftarNotifikasi()
          else ...[
            _seksi('Aktivitas toko', _aktivitas),
            const SizedBox(height: 20),
            _seksi('Pengingat', _pengingat),
            const SizedBox(height: 20),
            _seksi('Umum', _umum),
          ],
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

  Widget _buildDaftarNotifikasi() {
    if (_memuat) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    if (_error != null) {
      return ProfilCard(
        child: Column(
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 40, color: AppColors.textSoft),
            const SizedBox(height: 8),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: AppColors.body(fontSize: 13, color: ProfilUI.textSoft),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _muatNotifikasi,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    if (_daftar.isEmpty) {
      return ProfilCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Center(
            child: Column(
              children: [
                const Icon(Icons.notifications_none_rounded,
                    size: 42, color: AppColors.textSoft),
                const SizedBox(height: 8),
                Text(
                  'Belum ada notifikasi',
                  style: AppColors.heading(fontSize: 14.5),
                ),
                const SizedBox(height: 4),
                Text(
                  'Peringatan produk atau info penting dari admin tampil di sini.',
                  textAlign: TextAlign.center,
                  style: AppColors.body(fontSize: 12.5, color: ProfilUI.textSoft),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < _daftar.length; i++) ...[
          _kartuNotifikasi(_daftar[i]),
          if (i < _daftar.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _kartuNotifikasi(Map<String, dynamic> item) {
    final isPeringatan = item['is_peringatan'] == true;
    final menambahPelanggaran = item['menambah_pelanggaran'] == true;
    final tanggal = (item['tanggal'] ?? '').toString();
    final jam = (item['jam'] ?? '').toString();
    final waktu = [tanggal, jam].where((s) => s.isNotEmpty).join(' · ');

    final warnaLatarIkon = menambahPelanggaran
        ? AppColors.merah.withValues(alpha: 0.12)
        : (isPeringatan
            ? AppColors.orange.withValues(alpha: 0.14)
            : AppColors.hijauMuda);
    final warnaIkon = menambahPelanggaran
        ? AppColors.merah
        : (isPeringatan ? AppColors.orange : AppColors.textDark);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: menambahPelanggaran
              ? AppColors.merah.withValues(alpha: 0.35)
              : ProfilUI.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: warnaLatarIkon,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPeringatan
                  ? Icons.warning_amber_rounded
                  : Icons.notifications_none_rounded,
              size: 20,
              color: warnaIkon,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (item['judul'] ?? 'Notifikasi').toString(),
                  style: AppColors.heading(fontSize: 13.5),
                ),
                const SizedBox(height: 4),
                Text(
                  (item['pesan'] ?? '').toString(),
                  style: AppColors.body(
                    fontSize: 12.5,
                    color: AppColors.textDark,
                    height: 1.4,
                  ),
                ),
                if (waktu.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    waktu,
                    style: AppColors.body(fontSize: 11, color: ProfilUI.textSoft),
                  ),
                ],
              ],
            ),
          ),
        ],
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
            onChanged: (v) => setState(() => _nilai[o.kunci] = v),
          ),
        ],
      ),
    );
  }
}
