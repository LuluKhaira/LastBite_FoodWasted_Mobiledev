import 'package:flutter/material.dart';
import 'package:lastbite_foodwasted_mobiledev/core/config/api_config.dart';
import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';
import 'package:lastbite_foodwasted_mobiledev/services/api_service.dart';
import 'package:lastbite_foodwasted_mobiledev/features/mitra/pages/dashboard/mitra_dashboard_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/mitra/pages/produk/mitra_produk_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/mitra/pages/dashboard/widgets/mitra_bottom_nav.dart';
import 'package:lastbite_foodwasted_mobiledev/core/widgets/shimmer_loading/app_shimmer_loading.dart';
import 'package:lastbite_foodwasted_mobiledev/features/mitra/pages/pesanan/mitra_pesanan_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/mitra/pages/pesanan/widgets/scan_pesanan_bottomsheet.dart';
import 'package:lastbite_foodwasted_mobiledev/features/welcome_screen.dart';

import 'jam_buka_screen.dart';
import 'atur_lokasi_toko_screen.dart';
import 'ulasan_screen.dart';
import 'edit_profil_toko_screen.dart';
import 'pin_sandi_screen.dart';
import 'notifikasi_pengaturan_screen.dart';
import 'riwayat_transaksi_screen.dart';

class _UI {
  static Color get primaryText => AppColors.zaitun;
  static Color get primaryBg => AppColors.hijauMuda;
  static Color get textSoft => const Color(0xFF6B6B6B);
  static Color get border => AppColors.textSoft.withValues(alpha: 0.15);
}

class MitraProfilScreen extends StatefulWidget {
  final String phoneNumber;

  const MitraProfilScreen({super.key, required this.phoneNumber});

  @override
  State<MitraProfilScreen> createState() => _MitraProfilScreenState();
}

class _MitraProfilScreenState extends State<MitraProfilScreen> {
  bool _isLoading = true;
  String? _error;

  int? _idMitra;
  String _namaToko = 'Toko Mitra';
  String _alamat = '';
  String _deskripsi = '';
  String? _fotoProfilUrl;
  double _ratingRata = 0.0;
  int _jumlahUlasan = 0;
  int _pesananAktif = 0;
  bool _lokasiLengkap = false;
  double? _tokoLat;
  double? _tokoLng;
  int _jumlahPeringatan = 0;
  int _batasPeringatan = 3;
  bool _nonaktif = false;
  String? _pesanNonaktif;
  int _notifikasiBelumDibaca = 0;
  List<Map<String, dynamic>> _riwayatPeringatan = const [];

  @override
  void initState() {
    super.initState();
    _muatProfil();
    _muatJumlahPesanan();
  }

  Future<void> _muatProfil() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final data = await ApiService.getMitraDashboard(widget.phoneNumber);
    if (!mounted) return;

    if (data == null) {
      setState(() {
        _isLoading = false;
        _error = 'Gagal memuat profil toko. Periksa koneksi Anda.';
      });
      return;
    }

    final toko = Map<String, dynamic>.from(data['toko'] ?? {});
    final ringkasan = Map<String, dynamic>.from(data['ringkasan'] ?? {});
    final moderasi = Map<String, dynamic>.from(data['moderasi'] ?? {});
    final riwayatRaw = moderasi['riwayat_peringatan'];
    setState(() {
      _isLoading = false;
      _idMitra = (toko['id_mitra'] as num?)?.toInt();
      if (toko['nama'] != null && toko['nama'].toString().trim().isNotEmpty) {
        _namaToko = toko['nama'].toString().trim();
      }
      _alamat = (toko['alamat'] ?? '').toString().trim();
      _deskripsi = (toko['deskripsi'] ?? '').toString().trim();
      final resolvedFoto = ApiConfig.resolveImageUrl(toko['foto_profil']);
      _fotoProfilUrl = resolvedFoto.isNotEmpty ? resolvedFoto : null;
      _ratingRata = ((toko['rating_rata'] ?? ringkasan['rating_rata']) as num?)
              ?.toDouble() ??
          0.0;
      _jumlahUlasan =
          ((toko['jumlah_ulasan'] ?? ringkasan['jumlah_ulasan']) as num?)
                  ?.toInt() ??
              0;
      _lokasiLengkap = data['lokasi_lengkap'] == true;
      _tokoLat = (toko['latitude'] as num?)?.toDouble();
      _tokoLng = (toko['longitude'] as num?)?.toDouble();
      _jumlahPeringatan =
          (moderasi['jumlah_peringatan'] as num?)?.toInt() ?? 0;
      _batasPeringatan = (moderasi['batas_peringatan'] as num?)?.toInt() ?? 3;
      _nonaktif = moderasi['nonaktif'] == true;
      _pesanNonaktif = moderasi['pesan_nonaktif']?.toString();
      _notifikasiBelumDibaca =
          (moderasi['notifikasi_belum_dibaca'] as num?)?.toInt() ?? 0;
      _riwayatPeringatan = riwayatRaw is List
          ? riwayatRaw
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList()
          : const [];
    });
  }

  Future<void> _muatJumlahPesanan() async {
    final data = await ApiService.getMitraDashboard(widget.phoneNumber);
    if (data != null && mounted) {
      setState(() {
        _pesananAktif = int.tryParse('${data['pesanan_aktif']}') ?? 0;
      });
    }
  }

  void _buka(Widget halaman) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => halaman),
    );
  }

  Future<void> _editProfil() async {
    final hasil = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfilTokoScreen(
          namaToko: _namaToko,
          alamat: _alamat,
          deskripsi: _deskripsi,
          phoneNumber: widget.phoneNumber,
          fotoUrl: _fotoProfilUrl,
        ),
      ),
    );
    if (hasil != null && mounted) {
      setState(() {
        _namaToko = hasil['nama'] ?? _namaToko;
        _alamat = hasil['alamat'] ?? _alamat;
        _deskripsi = hasil['deskripsi'] ?? _deskripsi;
        if (hasil.containsKey('foto_profil')) {
          final fotoBaru = (hasil['foto_profil'] ?? '').trim();
          _fotoProfilUrl = fotoBaru.isNotEmpty ? fotoBaru : null;
        }
      });
      _muatProfil();
    }
  }

  Future<void> _keluar() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppColors.merahMuda,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.logout_rounded,
                    color: AppColors.merah, size: 28),
              ),
              const SizedBox(height: 16),
              Text(
                'Keluar dari akun toko?',
                textAlign: TextAlign.center,
                style: AppColors.heading(fontSize: 17),
              ),
              const SizedBox(height: 8),
              Text(
                'Kamu perlu masuk lagi untuk mengelola pesanan dan produk tokomu.',
                textAlign: TextAlign.center,
                style: AppColors.body(
                  fontSize: 13,
                  color: _UI.textSoft,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        side: BorderSide(color: _UI.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Batal',
                        style: AppColors.heading(fontSize: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.merah,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Ya, Keluar',
                        style: AppColors.heading(
                          fontSize: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (ya != true || !mounted) return;

    // Simpan messenger sebelum pindah halaman, karena context halaman ini
    // sudah tidak valid setelah semua route dihapus.
    final messenger = ScaffoldMessenger.of(context);

    await ApiService.logoutMitra();
    if (!mounted) return;

    // Kembali ke halaman Selamat Datang dan hapus semua halaman sebelumnya,
    // supaya tombol back tidak bisa kembali ke profil/dashboard.
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Berhasil keluar dari akun toko',
          style: AppColors.body(color: Colors.white),
        ),
        backgroundColor: AppColors.textDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      bottomNavigationBar: MitraBottomNav(
        currentIndex: 4,
        onDashboard: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                MitraDashboardScreen(phoneNumber: widget.phoneNumber),
          ),
        ),
        onProduk: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => MitraProdukScreen(phoneNumber: widget.phoneNumber),
          ),
        ),
        onScan: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (context) =>
                ScanPesananBottomSheet(phoneNumber: widget.phoneNumber),
          );
        },
        onPesanan: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                MitraPesananScreen(phoneNumber: widget.phoneNumber),
          ),
        ),
        onProfil: () {},
        pesananBadge: _pesananAktif,
      ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            await _muatProfil();
            await _muatJumlahPesanan();
          },
          color: _UI.primaryText,
          child: _isLoading
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: ListShimmerLoading(count: 3),
                )
              : _error != null
                  ? SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const SizedBox(height: 80),
                          const Icon(Icons.cloud_off_rounded,
                              size: 48, color: AppColors.textSoft),
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: AppColors.body(
                                fontSize: 13.5, color: _UI.textSoft),
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton(
                            onPressed: _muatProfil,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    children: [
                      // 1. HEADER (TANPA PANAH BACK)
                      _buildHeader(),

                      // 2. KONTEN BAWAH
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          children: [
                            const SizedBox(height: 60),
                            _buildStatistikKemitraan(),
                            const SizedBox(height: 16),
                            _buildBagianPeringatan(),
                            const SizedBox(height: 24),
                            _buildGridMenu(),
                            const SizedBox(height: 24),
                            _buildSectionTitle('PENGATURAN UMUM'),
                            const SizedBox(height: 10),
                            _buildMenuList(),
                            const SizedBox(height: 24),
                            _buildTombolKeluar(),
                            const SizedBox(height: 20),
                            _buildFooterVersion(),
                            const SizedBox(height: 80),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  // --- HEADER LENGKUNG HIJAU SEGAR + FOTO PROFIL ---
  Widget _buildHeader() {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          height: 180,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(40),
              bottomRight: Radius.circular(40),
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                top: -30,
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                left: -20,
                bottom: -40,
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    color: AppColors.orange.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: 30,
          child: Text(
            'Profil Toko',
            style: AppColors.heading(fontSize: 18, color: AppColors.textDark),
          ),
        ),
        Positioned(
          top: 120,
          child: GestureDetector(
            onTap: _editProfil,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: AppColors.hijauMuda,
                    child: ClipOval(
                      child: SizedBox(
                        width: 100,
                        height: 100,
                        child: (_fotoProfilUrl != null &&
                                _fotoProfilUrl!.isNotEmpty)
                            ? Image.network(
                                _fotoProfilUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.storefront_rounded,
                                  size: 50,
                                  color: AppColors.textDark,
                                ),
                              )
                            : const Icon(
                                Icons.storefront_rounded,
                                size: 50,
                                color: AppColors.textDark,
                              ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 2,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      size: 15,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- BAGIAN PERINGATAN MITRA ---
  Widget _buildBagianPeringatan() {
    final adaPeringatan = _jumlahPeringatan > 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _nonaktif
              ? AppColors.merah.withValues(alpha: 0.4)
              : _UI.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _nonaktif ? Icons.block_rounded : Icons.warning_amber_rounded,
                size: 20,
                color: _nonaktif
                    ? AppColors.merah
                    : (adaPeringatan ? AppColors.orange : _UI.primaryText),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Peringatan',
                  style: AppColors.heading(fontSize: 14.5),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _nonaktif
                      ? AppColors.merah.withValues(alpha: 0.12)
                      : (adaPeringatan
                          ? AppColors.orange.withValues(alpha: 0.14)
                          : AppColors.hijauMuda),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$_jumlahPeringatan dari $_batasPeringatan',
                  style: AppColors.heading(
                    fontSize: 12,
                    color: _nonaktif
                        ? AppColors.merah
                        : (adaPeringatan
                            ? AppColors.orange
                            : AppColors.textDark),
                  ),
                ),
              ),
            ],
          ),
          if (_nonaktif && (_pesanNonaktif?.isNotEmpty ?? false)) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.merah.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _pesanNonaktif!,
                style: AppColors.body(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.merah,
                  height: 1.4,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          if (_riwayatPeringatan.isEmpty)
            Text(
              'Belum ada riwayat peringatan.',
              style: AppColors.body(fontSize: 12.5, color: _UI.textSoft),
            )
          else
            Column(
              children: [
                for (var i = 0; i < _riwayatPeringatan.length && i < 5; i++)
                  Padding(
                    padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: _riwayatPeringatan[i]
                                        ['menambah_pelanggaran'] ==
                                    true
                                ? AppColors.merah
                                : AppColors.orange,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            (_riwayatPeringatan[i]['jenis_label'] ??
                                    'Peringatan')
                                .toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppColors.body(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          (_riwayatPeringatan[i]['tanggal'] ?? '').toString(),
                          style: AppColors.body(
                            fontSize: 11.5,
                            color: _UI.textSoft,
                          ),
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

  // --- STATISTIK KEMITRAAN ---
  Widget _buildStatistikKemitraan() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _UI.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            _namaToko,
            textAlign: TextAlign.center,
            style: AppColors.heading(fontSize: 18),
          ),
          if (_alamat.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              _alamat,
              textAlign: TextAlign.center,
              style: AppColors.body(fontSize: 12, color: _UI.textSoft),
            ),
          ],
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.hijauMuda),
          const SizedBox(height: 14),
          // Kartu rating murni informasi (tidak bisa ditekan, tanpa onTap/ripple)
          if (_jumlahUlasan > 0)
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.star_rounded,
                        color: Colors.amber, size: 22),
                    const SizedBox(width: 6),
                    Text(
                      _ratingRata.toStringAsFixed(1),
                      style: AppColors.heading(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '$_jumlahUlasan Ulasan',
                  style: AppColors.body(fontSize: 12, color: _UI.textSoft),
                ),
              ],
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.star_outline_rounded,
                    color: _UI.textSoft, size: 20),
                const SizedBox(width: 6),
                Text(
                  'Belum ada penilaian',
                  style: AppColors.body(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _UI.textSoft,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // --- GRID MENU (Jam Buka & Ulasan seimbang tanpa ruang kosong) ---
  Widget _buildGridMenu() {
    return Row(
      children: [
        Expanded(
          child: _buildGridItem(
            icon: Icons.access_time_rounded,
            label: 'Jam Buka',
            onTap: () => _buka(JamBukaScreen(phoneNumber: widget.phoneNumber)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildGridItem(
            icon: Icons.chat_bubble_outline,
            label: 'Ulasan',
            onTap: () => _buka(
              UlasanScreen(
                idMitra: _idMitra,
                namaToko: _namaToko,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGridItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _UI.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _UI.primaryBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.textDark, size: 20),
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: AppColors.heading(fontSize: 13.5),
            ),
          ],
        ),
      ),
    );
  }

  // --- MENU LIST ---
  Widget _buildMenuList() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _UI.border),
      ),
      child: Column(
        children: [
          _buildMenuItem(
            icon: Icons.person_outline,
            title: 'Edit Profil Toko',
            onTap: _editProfil,
          ),
          _buildDivider(),
          _buildMenuItem(
            icon: Icons.location_on_outlined,
            title: 'Atur Lokasi Toko',
            badge: _lokasiLengkap ? null : 'Belum diatur',
            onTap: () async {
              final ok = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => AturLokasiTokoScreen(
                    phoneNumber: widget.phoneNumber,
                    initialLat: _tokoLat,
                    initialLng: _tokoLng,
                    initialAlamat: _alamat,
                  ),
                ),
              );
              if (ok == true && mounted) {
                _muatProfil();
              }
            },
          ),
          _buildDivider(),
          _buildMenuItem(
            icon: Icons.lock_outline,
            title: 'PIN & Kata Sandi',
            onTap: () => _buka(PinSandiScreen(phoneNumber: widget.phoneNumber)),
          ),
          _buildDivider(),
          _buildMenuItem(
            icon: Icons.notifications_none,
            title: 'Notifikasi',
            badge: _notifikasiBelumDibaca > 0
                ? '$_notifikasiBelumDibaca baru'
                : null,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => NotifikasiPengaturanScreen(
                    phoneNumber: widget.phoneNumber,
                  ),
                ),
              );
              if (mounted) _muatProfil();
            },
          ),
          _buildDivider(),
          _buildMenuItem(
            icon: Icons.receipt_long_outlined,
            title: 'Riwayat Transaksi',
            onTap: () => _buka(
              RiwayatTransaksiScreen(phoneNumber: widget.phoneNumber),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    String? badge,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textDark, size: 22),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: AppColors.body(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
            if (badge != null) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.orange.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badge,
                  style: AppColors.body(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Icon(Icons.chevron_right, color: _UI.textSoft, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildTombolKeluar() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton.icon(
        onPressed: _keluar,
        icon: const Icon(Icons.logout, color: AppColors.merah, size: 20),
        label: Text(
          'Keluar dari Akun Toko',
          style: AppColors.heading(fontSize: 14, color: AppColors.merah),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.merahMuda,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  Widget _buildFooterVersion() {
    return Column(
      children: [
        Text(
          'Lastbite Partner v1.4.2',
          style: AppColors.body(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _UI.textSoft),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.eco, size: 14, color: AppColors.primary),
            const SizedBox(width: 4),
            Text(
              'Mendukung Gerakan Zero Food Waste Indonesia',
              style: AppColors.body(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppColors.body(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.8,
        color: _UI.textSoft,
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 50,
      endIndent: 16,
      color: AppColors.bg,
    );
  }
}