import 'package:flutter/material.dart';
import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';
// ApiService MITRA (lib/services). Dipakai hanya untuk loginMitra.
import 'package:lastbite_foodwasted_mobiledev/services/api_service.dart';
// ApiService PEMBELI: login() menyimpan token ke SharedPreferences ('token').
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/beranda/api_service.dart'
    as pembeli_api;
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/beranda/halaman_beranda.dart';
import 'package:lastbite_foodwasted_mobiledev/features/mitra/pages/dashboard/mitra_dashboard_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/mitra/pages/register/mitra_menunggu_verifikasi_screen.dart';
import 'widgets/auth_ui.dart';
import 'daftar_screen.dart';
import 'lupa_kata_sandi_screen.dart';

class MasukScreen extends StatefulWidget {
  const MasukScreen({super.key});

  @override
  State<MasukScreen> createState() => _MasukScreenState();
}

class _MasukScreenState extends State<MasukScreen> {
  final _form = GlobalKey<FormState>();
  final _id = TextEditingController();
  final _sandi = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _id.dispose();
    _sandi.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);

    final identifier = _id.text.trim();
    final sandi = _sandi.text.trim();

    // 1) Coba sebagai PEMBELI (tabel users) -> POST /api/login.
    //    login() menyimpan token, jadi Favorit/Pesanan/Profil tidak lagi 401.
    String? pesanPembeli;
    try {
      await pembeli_api.ApiService.login(identifier, sandi);
      if (!mounted) return;
      setState(() => _loading = false);
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const BerandaScreen()),
        (_) => false,
      );
      return;
    } catch (e) {
      pesanPembeli = e.toString();
      // Server tidak terjangkau: tampilkan itu, jangan lanjut menebak akun mitra.
      if (pesanPembeli.contains('Tidak bisa terhubung')) {
        if (!mounted) return;
        setState(() => _loading = false);
        authSnack(context, pesanPembeli.replaceFirst('Exception: ', ''),
            error: true);
        return;
      }
    }
    if (!mounted) return;

    // 2) Tidak cocok sebagai pembeli -> coba sebagai MITRA (tabel mitras) -> POST /api/login-mitra
    final mitra = await ApiService.loginMitra(identifier, sandi);
    if (!mounted) return;
    setState(() => _loading = false);

    if (mitra['ok'] == true) {
      final data = mitra['data'];
      final noWa = (data is Map && data['mitra'] is Map)
          ? (data['mitra']['no_whatsapp'] ?? identifier).toString()
          : identifier;
      // TODO: simpan token dari data['token'] bila diperlukan
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => MitraDashboardScreen(phoneNumber: noWa),
        ),
        (_) => false,
      );
      return;
    }

    // 3) Dua-duanya gagal. Kalau akun mitra sedang menunggu verifikasi / ditolak,
    //    arahkan ke layar Menunggu Verifikasi; jika belum lengkap, tampilkan pesan statusnya.
    final statusMitra = '${mitra['status'] ?? ''}'.toLowerCase();
    final phoneMitra = '${mitra['phone'] ?? identifier}'.trim();
    if (statusMitra == 'menunggu_verifikasi' || statusMitra == 'ditolak') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MitraMenungguVerifikasiScreen(phoneNumber: phoneMitra),
        ),
      );
      return;
    }

    final pesanMitra = '${mitra['message'] ?? ''}';
    if (pesanMitra.contains('belum disetujui')) {
      authSnack(context, pesanMitra, error: true);
    } else {
      authSnack(
        context,
        'Nama pengguna/nomor HP atau kata sandi salah.',
        error: true,
      );
    }
  }

  Future<void> _lupaKataSandi() async {
    final identifier = await Navigator.push<String>(
      context,
      authRoute(
        LupaKataSandiScreen(initialIdentifier: _id.text.trim()),
      ),
    );
    if (identifier != null && identifier.isNotEmpty && mounted) {
      _id.text = identifier;
      _sandi.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Masuk',
      subtitle:
          'Senang melihatmu lagi. Masuk untuk lanjut menyelamatkan makanan surplus dari toko terdekat.',
      badgeText: 'Selamat Datang',
      headerIcon: Icons.eco_rounded,
      formKey: _form,
      children: [
        AuthField(
          controller: _id,
          label: 'Nama Pengguna atau Nomor HP',
          hint: 'nama pengguna (maks. 8) atau 0812xxxxxxxx',
          icon: Icons.person_outline_rounded,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.next,
          validator: authValidasiNamaPenggunaAtauHp,
        ),
        AuthField(
          controller: _sandi,
          label: 'Kata Sandi',
          hint: 'Masukkan kata sandimu',
          icon: Icons.lock_outline_rounded,
          password: true,
          textInputAction: TextInputAction.done,
          validator: (v) =>
              (v ?? '').isEmpty ? 'Kata sandi wajib diisi' : null,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: GestureDetector(
            onTap: _lupaKataSandi,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14, top: 2),
              child: Text(
                'Lupa kata sandi?',
                style: AppColors.body(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AuthUI.orangeText,
                ),
              ),
            ),
          ),
        ),
        AuthButton(
          label: 'Masuk',
          icon: Icons.login_rounded,
          onPressed: _masuk,
          loading: _loading,
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: AppColors.hijauMuda.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 18,
                color: AppColors.zaitun,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Mitra masuk dengan nomor HP terdaftar. Pelanggan masuk dengan nama pengguna atau nomor HP.',
                  style: AppColors.body(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        AuthBottomLink(
          teks: 'Belum punya akun?',
          aksi: 'Daftar',
          onTap: () => Navigator.pushReplacement(
            context,
            authRoute(const DaftarScreen()),
          ),
        ),
      ],
    );
  }
}