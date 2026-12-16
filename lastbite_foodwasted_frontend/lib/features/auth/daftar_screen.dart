import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lastbite_foodwasted_mobiledev/services/api_service.dart';

import '../pelanggan/daftar/verifikasi_otp.dart';
import 'masuk_screen.dart';
import 'widgets/auth_ui.dart';

class DaftarScreen extends StatefulWidget {
  const DaftarScreen({super.key});

  @override
  State<DaftarScreen> createState() => _DaftarScreenState();
}

class _DaftarScreenState extends State<DaftarScreen> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _namaPengguna = TextEditingController();
  final _phone = TextEditingController();
  final _sandi = TextEditingController();
  bool _setuju = false;
  bool _loading = false;

  @override
  void dispose() {
    _nama.dispose();
    _namaPengguna.dispose();
    _phone.dispose();
    _sandi.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) return;
    if (!_setuju) {
      authSnack(
        context,
        'Setujui Syarat & Ketentuan terlebih dahulu',
        error: true,
      );
      return;
    }
    setState(() => _loading = true);

    final phoneInput = _phone.text.trim();
    final success = await ApiService.registerPhonePembeli(
      name: _nama.text.trim(),
      namaPengguna: _namaPengguna.text.trim(),
      phone: phoneInput,
      password: _sandi.text.trim(),
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (success) {
      authSnack(context, 'Kode OTP berhasil dikirim ke WhatsApp.');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              OtpVerificationScreen(phone: phoneInput, purpose: 'register'),
        ),
      );
    } else {
      authSnack(
        context,
        ApiService.lastErrorMessage ?? 'Gagal mengirim OTP.',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Daftar',
      subtitle:
          'Buat akun pelanggan baru dengan nama pengguna dan nomor HP aktif untuk mulai menyelamatkan makanan.',
      badgeText: 'Akun Baru',
      headerIcon: Icons.volunteer_activism_rounded,
      formKey: _form,
      children: [
        AuthField(
          controller: _nama,
          label: 'Nama Lengkap',
          hint: 'Masukkan nama lengkapmu',
          icon: Icons.person_outline_rounded,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          validator: (v) {
            final t = (v ?? '').trim();
            if (t.isEmpty) return 'Nama wajib diisi';
            if (t.length < 3) return 'Nama minimal 3 karakter';
            return null;
          },
        ),
        AuthField(
          controller: _namaPengguna,
          label: 'Nama Pengguna (maks. 8 karakter)',
          hint: 'Contoh: budi_99',
          icon: Icons.alternate_email_rounded,
          maxLength: 8,
          textInputAction: TextInputAction.next,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9_]')),
          ],
          helperText: 'Dipakai untuk masuk sebagai pelanggan (3–8 karakter).',
          validator: authValidasiNamaPengguna,
        ),
        AuthField(
          controller: _phone,
          label: 'Nomor HP / WhatsApp',
          hint: '0812xxxxxxxx',
          icon: Icons.phone_android_rounded,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          helperText:
              'Kode OTP dikirim via WhatsApp. Gunakan nomor berbeda dari akun mitra.',
          validator: authValidasiHp,
        ),
        AuthField(
          controller: _sandi,
          label: 'Kata Sandi',
          hint: 'Buat kata sandi',
          icon: Icons.lock_outline_rounded,
          password: true,
          textInputAction: TextInputAction.done,
          helperText: 'Minimal 8 karakter dengan kombinasi huruf dan angka.',
          validator: (v) {
            final t = v ?? '';
            if (t.length < 8) return 'Minimal 8 karakter';
            if (!RegExp(r'[A-Za-z]').hasMatch(t) ||
                !RegExp(r'\d').hasMatch(t)) {
              return 'Gunakan kombinasi huruf dan angka';
            }
            return null;
          },
        ),
        const SizedBox(height: 2),
        AuthSwitchRow(
          label:
              'Saya menyetujui Syarat & Ketentuan serta Kebijakan Privasi LastBite',
          value: _setuju,
          onChanged: (v) => setState(() => _setuju = v),
        ),
        const SizedBox(height: 18),
        AuthButton(
          label: 'Daftar Sekarang',
          icon: Icons.arrow_forward_rounded,
          onPressed: _daftar,
          loading: _loading,
        ),
        const SizedBox(height: 20),
        AuthBottomLink(
          teks: 'Sudah punya akun?',
          aksi: 'Masuk',
          onTap: () => Navigator.pushReplacement(
            context,
            authRoute(const MasukScreen()),
          ),
        ),
      ],
    );
  }
}
