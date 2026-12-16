import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';
import 'package:lastbite_foodwasted_mobiledev/services/api_service.dart';

import 'widgets/auth_ui.dart';

/// Alur Lupa Kata Sandi untuk Pembeli & Mitra lewat OTP Email atau WhatsApp.
class LupaKataSandiScreen extends StatefulWidget {
  final String initialIdentifier;

  const LupaKataSandiScreen({
    super.key,
    this.initialIdentifier = '',
  });

  @override
  State<LupaKataSandiScreen> createState() => _LupaKataSandiScreenState();
}

class _LupaKataSandiScreenState extends State<LupaKataSandiScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _idCtrl;
  final _otpCtrl = TextEditingController();
  final _sandiBaruCtrl = TextEditingController();
  final _konfirmasiCtrl = TextEditingController();

  bool _kodeTerkirim = false;
  bool _loading = false;
  String _channel = 'whatsapp';
  String _targetLabel = '';
  int _sisaDetik = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _idCtrl = TextEditingController(text: widget.initialIdentifier.trim());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _idCtrl.dispose();
    _otpCtrl.dispose();
    _sandiBaruCtrl.dispose();
    _konfirmasiCtrl.dispose();
    super.dispose();
  }

  void _mulaiHitungMundur(int detik) {
    _timer?.cancel();
    setState(() => _sisaDetik = detik);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_sisaDetik <= 1) {
        t.cancel();
        setState(() => _sisaDetik = 0);
      } else {
        setState(() => _sisaDetik--);
      }
    });
  }

  Future<void> _kirimOtp() async {
    FocusScope.of(context).unfocus();
    if (!_kodeTerkirim && !(_form.currentState?.validate() ?? false)) return;
    if (_idCtrl.text.trim().isEmpty) {
      authSnack(context, 'Masukkan email atau nomor HP terlebih dahulu.', error: true);
      return;
    }

    setState(() => _loading = true);
    final res = await ApiService.kirimOtpLupaSandi(_idCtrl.text.trim());
    if (!mounted) return;
    setState(() => _loading = false);

    if (res['ok'] == true) {
      setState(() {
        _kodeTerkirim = true;
        _channel = '${res['channel'] ?? 'whatsapp'}';
        _targetLabel = '${res['target'] ?? _idCtrl.text.trim()}';
      });
      _mulaiHitungMundur((res['resend_seconds'] as int?) ?? 60);
      authSnack(context, '${res['message'] ?? 'Kode OTP terkirim.'}');
    } else {
      authSnack(
        context,
        '${res['message'] ?? 'Gagal mengirim kode OTP.'}',
        error: true,
      );
    }
  }

  Future<void> _simpanSandiBaru() async {
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) return;

    setState(() => _loading = true);
    final res = await ApiService.resetSandiDenganOtp(
      identifier: _idCtrl.text.trim(),
      code: _otpCtrl.text.trim(),
      password: _sandiBaruCtrl.text,
      passwordConfirmation: _konfirmasiCtrl.text,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (res['ok'] == true) {
      authSnack(
        context,
        '${res['message'] ?? 'Kata sandi berhasil diperbarui.'}',
      );
      Navigator.pop<String>(context, _idCtrl.text.trim());
    } else {
      authSnack(
        context,
        '${res['message'] ?? 'Gagal memperbarui kata sandi.'}',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Lupa Kata Sandi',
      subtitle: _kodeTerkirim
          ? 'Masukkan kode 6 digit dari WhatsApp dan buat kata sandi baru.'
          : 'Masukkan nama pengguna (maks. 8) atau nomor WhatsApp terdaftar untuk menerima kode reset.',
      badgeText: 'Pemulihan Akun',
      headerIcon: Icons.lock_reset_rounded,
      formKey: _form,
      children: [
        if (!_kodeTerkirim) ...[
          AuthField(
            controller: _idCtrl,
            label: 'Nama Pengguna atau Nomor WhatsApp',
            hint: 'nama pengguna atau 0812xxxxxxxx',
            icon: Icons.person_outline_rounded,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            helperText: 'Kode OTP akan dikirim ke WhatsApp yang terhubung.',
            validator: authValidasiNamaPenggunaAtauHp,
          ),
          const SizedBox(height: 8),
          AuthButton(
            label: 'Kirim Kode Verifikasi',
            icon: Icons.send_rounded,
            loading: _loading,
            onPressed: _kirimOtp,
          ),
        ] else ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppColors.hijauMuda.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.55),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.white,
                  child: Icon(
                    _channel == 'email'
                        ? Icons.mark_email_read_outlined
                        : Icons.chat_bubble_outline_rounded,
                    size: 18,
                    color: AppColors.zaitun,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kode dikirim ke WhatsApp',
                        style: AppColors.body(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.zaitun,
                        ),
                      ),
                      Text(
                        _targetLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppColors.body(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() {
                            _kodeTerkirim = false;
                            _otpCtrl.clear();
                          }),
                  child: Text(
                    'Ubah',
                    style: AppColors.body(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AuthUI.orangeText,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 6),
            child: Text(
              'Kode Verifikasi (6 Digit)',
              style: AppColors.body(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: TextFormField(
              controller: _otpCtrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: AppColors.heading(
                fontSize: 18,
                letterSpacing: 6,
              ),
              decoration: InputDecoration(
                counterText: '',
                hintText: '••••••',
                hintStyle: AppColors.heading(
                  fontSize: 18,
                  letterSpacing: 6,
                  color: AppColors.textSoft.withValues(alpha: 0.5),
                ),
                filled: true,
                fillColor: const Color(0xFFF5F7F1),
                prefixIcon: const Icon(
                  Icons.pin_outlined,
                  size: 20,
                  color: AppColors.zaitun,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: AppColors.textSoft.withValues(alpha: 0.22),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: AppColors.textSoft.withValues(alpha: 0.22),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide:
                      const BorderSide(color: AppColors.zaitun, width: 1.8),
                ),
              ),
              validator: (v) => (v ?? '').trim().length == 6
                  ? null
                  : 'Masukkan 6 digit kode OTP',
            ),
          ),
          AuthField(
            controller: _sandiBaruCtrl,
            label: 'Kata Sandi Baru',
            hint: 'Minimal 8 karakter (huruf & angka)',
            icon: Icons.lock_outline_rounded,
            password: true,
            textInputAction: TextInputAction.next,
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
          AuthField(
            controller: _konfirmasiCtrl,
            label: 'Konfirmasi Kata Sandi Baru',
            hint: 'Ulangi kata sandi baru',
            icon: Icons.verified_user_outlined,
            password: true,
            textInputAction: TextInputAction.done,
            validator: (v) => v != _sandiBaruCtrl.text
                ? 'Konfirmasi kata sandi tidak sama'
                : null,
          ),
          const SizedBox(height: 6),
          AuthButton(
            label: 'Simpan Kata Sandi Baru',
            icon: Icons.check_rounded,
            loading: _loading,
            onPressed: _simpanSandiBaru,
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: (_loading || _sisaDetik > 0) ? null : _kirimOtp,
              child: Text(
                _sisaDetik > 0
                    ? 'Kirim ulang kode dalam ${_sisaDetik}d'
                    : 'Tidak menerima kode? Kirim ulang',
                style: AppColors.body(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: _sisaDetik > 0
                      ? AuthUI.textSoft
                      : AuthUI.orangeText,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        AuthBottomLink(
          teks: 'Ingat kata sandimu?',
          aksi: 'Kembali Masuk',
          onTap: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
