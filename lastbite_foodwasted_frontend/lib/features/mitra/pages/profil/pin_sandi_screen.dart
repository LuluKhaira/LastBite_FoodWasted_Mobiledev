import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';
import 'package:lastbite_foodwasted_mobiledev/services/api_service.dart';
import 'widgets/profil_ui.dart';

class PinSandiScreen extends StatefulWidget {
  final String phoneNumber;

  const PinSandiScreen({super.key, required this.phoneNumber});

  @override
  State<PinSandiScreen> createState() => _PinSandiScreenState();
}

class _PinSandiScreenState extends State<PinSandiScreen> {
  final _form = GlobalKey<FormState>();
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _konfirmasi = TextEditingController();
  final List<bool> _lihat = [false, false, false];

  bool _modePin = true;
  bool _memuatStatus = true;
  bool _hasPin = false;
  bool _hasPassword = true;
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    _muatStatusKeamanan();
  }

  Future<void> _muatStatusKeamanan() async {
    try {
      final res = await ApiService.getStatusKeamananMitra(widget.phoneNumber);
      if (!mounted) return;
      setState(() {
        _hasPin = res['has_pin'] == true;
        _hasPassword = res['has_password'] != false;
        _memuatStatus = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _memuatStatus = false);
    }
  }

  @override
  void dispose() {
    _lama.dispose();
    _baru.dispose();
    _konfirmasi.dispose();
    super.dispose();
  }

  void _ganti(bool pin) {
    if (_modePin == pin) return;
    setState(() {
      _modePin = pin;
      _lama.clear();
      _baru.clear();
      _konfirmasi.clear();
      _lihat.setAll(0, [false, false, false]);
    });
  }

  bool get _butuhInputLama => _modePin ? _hasPin : _hasPassword;

  Future<void> _simpan() async {
    if (_menyimpan || !(_form.currentState?.validate() ?? false)) return;
    setState(() => _menyimpan = true);

    final res = await ApiService.simpanKeamananMitra(
      phoneNumber: widget.phoneNumber,
      mode: _modePin ? 'pin' : 'password',
      lama: _butuhInputLama ? _lama.text : null,
      baru: _baru.text,
    );

    if (!mounted) return;
    setState(() => _menyimpan = false);

    if (res['ok'] == true) {
      if (_modePin) {
        _hasPin = true;
      }
      profilSnack(
        context,
        '${res['message'] ?? (_modePin ? 'PIN berhasil diperbarui' : 'Kata sandi berhasil diperbarui')}',
      );
      Navigator.pop(context, true);
    } else {
      profilSnack(
        context,
        '${res['message'] ?? 'Gagal memperbarui keamanan akun.'}',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final labelTombol = _modePin
        ? (_hasPin ? 'Simpan PIN Baru' : 'Buat PIN Baru')
        : 'Simpan Kata Sandi Baru';

    return ProfilSubScaffold(
      title: 'PIN & Kata Sandi',
      bottom: ProfilButton(
        label: labelTombol,
        icon: Icons.lock_outline_rounded,
        loading: _menyimpan,
        onPressed: _memuatStatus ? () {} : _simpan,
      ),
      child: _memuatStatus
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          : Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _pilihMode(),
                  const SizedBox(height: 20),
                  if (_butuhInputLama)
                    _field(
                      i: 0,
                      c: _lama,
                      label: _modePin ? 'PIN lama' : 'Kata sandi lama',
                      validator: (v) =>
                          (v ?? '').isEmpty ? 'Wajib diisi' : null,
                    ),
                  _field(
                    i: 1,
                    c: _baru,
                    label: _modePin
                        ? (_hasPin ? 'PIN baru (6 digit)' : 'Buat PIN (6 digit)')
                        : 'Kata sandi baru',
                    validator: (v) {
                      final t = v ?? '';
                      if (_modePin) {
                        if (t.length != 6) return 'PIN harus 6 digit';
                      } else {
                        if (t.length < 8) return 'Minimal 8 karakter';
                        if (!RegExp(r'[A-Za-z]').hasMatch(t) ||
                            !RegExp(r'\d').hasMatch(t)) {
                          return 'Gunakan kombinasi huruf dan angka';
                        }
                      }
                      if (_butuhInputLama && t == _lama.text) {
                        return 'Tidak boleh sama dengan yang lama';
                      }
                      return null;
                    },
                  ),
                  _field(
                    i: 2,
                    c: _konfirmasi,
                    label: _modePin
                        ? 'Konfirmasi PIN baru'
                        : 'Konfirmasi kata sandi baru',
                    validator: (v) =>
                        (v ?? '') != _baru.text ? 'Konfirmasi tidak cocok' : null,
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.hijauMuda,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.shield_outlined,
                            size: 20, color: AppColors.textDark),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _modePin
                                ? 'Jangan bagikan PIN ke siapa pun, termasuk pihak yang mengaku dari Last Bite.'
                                : 'Gunakan kata sandi unik yang tidak dipakai di aplikasi lain.',
                            style: AppColors.body(fontSize: 12.5, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _pilihMode() {
    Widget item(String label, bool pin) {
      final aktif = _modePin == pin;
      return Expanded(
        child: GestureDetector(
          onTap: () => _ganti(pin),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: aktif ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              label,
              style: AppColors.body(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: aktif ? AppColors.textDark : ProfilUI.textSoft,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.hijauMuda,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          item(_hasPin ? 'Ubah PIN' : 'Buat PIN', true),
          item('Ubah Kata Sandi', false),
        ],
      ),
    );
  }

  Widget _field({
    required int i,
    required TextEditingController c,
    required String label,
    required String? Function(String?) validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        key: ValueKey('$_modePin-$i'),
        controller: c,
        obscureText: !_lihat[i],
        keyboardType:
            _modePin ? TextInputType.number : TextInputType.visiblePassword,
        inputFormatters: _modePin
            ? [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ]
            : null,
        style: AppColors.body(fontSize: 15, fontWeight: FontWeight.w700),
        decoration: profilInput(
          label: label,
          icon: Icons.lock_outline_rounded,
          suffix: IconButton(
            icon: Icon(
              _lihat[i]
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: ProfilUI.textSoft,
            ),
            onPressed: () => setState(() => _lihat[i] = !_lihat[i]),
          ),
        ),
        validator: validator,
      ),
    );
  }
}
