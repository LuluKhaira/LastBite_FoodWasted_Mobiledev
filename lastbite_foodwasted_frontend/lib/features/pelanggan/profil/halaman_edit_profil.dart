import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/config/api_config.dart';
import '../../../core/utils/image_upload_helper.dart';
import '../beranda/api_service.dart';
import '../beranda/beranda_widgets.dart';
import 'halaman_profil.dart';

/// Halaman penuh untuk mengedit profil pelanggan (foto, nama, nama pengguna, nomor HP).
class HalamanEditProfil extends StatefulWidget {
  final ProfilData data;

  const HalamanEditProfil({super.key, required this.data});

  @override
  State<HalamanEditProfil> createState() => _HalamanEditProfilState();
}

class _HalamanEditProfilState extends State<HalamanEditProfil> {
  final _form = GlobalKey<FormState>();

  late final TextEditingController _nama;
  late final TextEditingController _namaPengguna;
  late final TextEditingController _phone;

  Uint8List? _fotoBytes;
  String? _fotoNama;
  String? _fotoLamaUrl;
  bool _hapusFoto = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nama = TextEditingController(text: widget.data.name);
    _namaPengguna = TextEditingController(text: widget.data.namaPengguna);
    _phone = TextEditingController(text: widget.data.phone);
    final url = ApiConfig.resolveImageUrl(widget.data.fotoProfil);
    _fotoLamaUrl = url.isNotEmpty ? url : null;
  }

  @override
  void dispose() {
    _nama.dispose();
    _namaPengguna.dispose();
    _phone.dispose();
    super.dispose();
  }

  bool get _adaFotoTampil =>
      _fotoBytes != null || (!_hapusFoto && (_fotoLamaUrl?.isNotEmpty ?? false));

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg, style: LbText.body(13, color: Colors.white)),
          backgroundColor: error ? LbColors.peachDeep : LbColors.forest,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
  }

  Future<void> _pilihFoto() async {
    if (_saving) return;

    if (!_isMobilePlatform) {
      await _ambilGambar(ImageSource.gallery);
      return;
    }

    final aksi = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Text('Ubah Foto Profil',
                  style: LbText.heading(16, weight: FontWeight.w700)),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: LbColors.sageLight,
                  child: Icon(Icons.photo_library_outlined, color: LbColors.forest),
                ),
                title: Text('Pilih dari Galeri',
                    style: LbText.body(14, weight: FontWeight.w700, color: LbColors.forest)),
                onTap: () => Navigator.pop(ctx, 'galeri'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: LbColors.sageLight,
                  child: Icon(Icons.photo_camera_outlined, color: LbColors.forest),
                ),
                title: Text('Ambil Foto dari Kamera',
                    style: LbText.body(14, weight: FontWeight.w700, color: LbColors.forest)),
                onTap: () => Navigator.pop(ctx, 'kamera'),
              ),
              if (_adaFotoTampil)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: LbColors.peachLight,
                    child: Icon(Icons.delete_outline_rounded, color: LbColors.peachDeep),
                  ),
                  title: Text('Hapus Foto Profil',
                      style: LbText.body(14, weight: FontWeight.w700, color: LbColors.peachDeep)),
                  onTap: () => Navigator.pop(ctx, 'hapus'),
                ),
            ],
          ),
        ),
      ),
    );

    if (!mounted || aksi == null) return;
    if (aksi == 'hapus') {
      _tandaiHapusFoto();
      return;
    }
    await _ambilGambar(aksi == 'kamera' ? ImageSource.camera : ImageSource.gallery);
  }

  void _tandaiHapusFoto() {
    setState(() {
      _fotoBytes = null;
      _fotoNama = null;
      _hapusFoto = true;
    });
  }

  Future<void> _ambilGambar(ImageSource source) async {
    try {
      final picked = await ImageUploadHelper.pickValidatedImage(
        source: source,
        onError: (msg) {
          if (mounted) _snack(msg, error: true);
        },
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      final err = ImageUploadHelper.validateBytes(bytes, fileName: picked.name);
      if (err != null) {
        _snack(err, error: true);
        return;
      }
      setState(() {
        _fotoBytes = bytes;
        _fotoNama = picked.name.isEmpty ? 'profil.jpg' : picked.name;
        _hapusFoto = false;
      });
    } catch (e) {
      if (mounted) {
        _snack('Tidak bisa membuka pemilih gambar ($e)', error: true);
      }
    }
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    if (_saving || !(_form.currentState?.validate() ?? false)) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final uname = _namaPengguna.text.trim().toLowerCase();
      final phone = _phone.text.trim();
      await ApiService.updateProfil(
        name: _nama.text.trim(),
        namaPengguna: uname.isEmpty ? null : uname,
        phone: phone.isEmpty ? null : phone,
        fotoBytes: _fotoBytes,
        fotoNama: _fotoNama,
        hapusFoto: _hapusFoto,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  InputDecoration _deco({
    required String label,
    required String hint,
    required IconData icon,
    String? helper,
  }) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        helperStyle: LbText.body(11.5, color: LbColors.textGrey),
        labelStyle: LbText.body(13, color: LbColors.textGrey),
        prefixIcon: Icon(icon, color: LbColors.sageDeep, size: 21),
        filled: true,
        fillColor: Colors.white,
        counterText: '',
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: LbColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: LbColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: LbColors.sageDeep, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: LbColors.peachDeep),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: LbColors.peachDeep, width: 1.6),
        ),
      );

  Widget _buildAvatar() {
    Widget fallback() => Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [LbColors.sage, LbColors.sageDeep],
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            widget.data.inisial,
            style: LbText.heading(28, weight: FontWeight.w700, color: Colors.white),
          ),
        );

    Widget isi;
    if (_fotoBytes != null) {
      isi = Image.memory(_fotoBytes!, width: 92, height: 92, fit: BoxFit.cover);
    } else if (!_hapusFoto && _fotoLamaUrl != null && _fotoLamaUrl!.isNotEmpty) {
      isi = Image.network(
        _fotoLamaUrl!,
        width: 92,
        height: 92,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback(),
      );
    } else {
      isi = fallback();
    }

    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: _pilihFoto,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: LbColors.border),
                  ),
                  child: ClipOval(
                    child: SizedBox(width: 92, height: 92, child: isi),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: LbColors.forest,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.5),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _pilihFoto,
            child: Text(
              'Ketuk untuk ubah foto profil',
              style: LbText.body(
                12.5,
                weight: FontWeight.w700,
                color: LbColors.sageDeep,
              ),
            ),
          ),
          if (_adaFotoTampil && !_isMobilePlatform) ...[
            const SizedBox(height: 4),
            GestureDetector(
              onTap: _tandaiHapusFoto,
              child: Text(
                'Hapus foto',
                style: LbText.body(
                  12,
                  weight: FontWeight.w700,
                  color: LbColors.peachDeep,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      backgroundColor: LbColors.offWhite,
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 12,
              left: 16,
              right: 16,
              bottom: 20,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [LbColors.sage, LbColors.sageDeep],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.24),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Edit Profil',
                    textAlign: TextAlign.center,
                    style: LbText.heading(
                      18,
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildAvatar(),
                    const SizedBox(height: 22),
                    TextFormField(
                      controller: _nama,
                      textCapitalization: TextCapitalization.words,
                      style: LbText.body(
                          14.5, weight: FontWeight.w700, color: LbColors.forest),
                      decoration: _deco(
                        label: 'Nama Lengkap',
                        hint: 'Masukkan nama lengkap',
                        icon: Icons.person_outline_rounded,
                      ),
                      validator: (v) {
                        final t = (v ?? '').trim();
                        if (t.isEmpty) return 'Nama wajib diisi';
                        if (t.length < 2) return 'Minimal 2 karakter';
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _namaPengguna,
                      maxLength: 8,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9_]')),
                      ],
                      style: LbText.body(
                          14.5, weight: FontWeight.w700, color: LbColors.forest),
                      decoration: _deco(
                        label: 'Nama Pengguna (maks. 8 karakter)',
                        hint: 'Contoh: rara_99',
                        icon: Icons.alternate_email_rounded,
                        helper: 'Dipakai untuk masuk (3–8 karakter, huruf/angka/_).',
                      ),
                      validator: (v) {
                        final t = (v ?? '').trim();
                        if (t.isEmpty) return null;
                        if (t.length < 3) return 'Minimal 3 karakter';
                        if (t.length > 8) return 'Maksimal 8 karakter';
                        if (!RegExp(r'^[A-Za-z0-9_]+$').hasMatch(t)) {
                          return 'Hanya huruf, angka, dan _';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: LbText.body(
                          14.5, weight: FontWeight.w700, color: LbColors.forest),
                      decoration: _deco(
                        label: 'Nomor HP / WhatsApp',
                        hint: '0812xxxxxxxx atau 62812xxxxxxxx',
                        icon: Icons.phone_outlined,
                      ),
                      validator: (v) {
                        final t = (v ?? '').trim();
                        if (t.isEmpty) return null;
                        if (t.length < 9 || t.length > 15) {
                          return 'Format nomor HP tidak valid';
                        }
                        return null;
                      },
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: LbColors.peachLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          _error!,
                          style: LbText.body(
                            12.5,
                            weight: FontWeight.w700,
                            color: LbColors.peachDeep,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + bottomPad),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _saving ? null : _simpan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: LbColors.sageDeep,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: LbColors.sageDeep.withValues(alpha: 0.6),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.3,
                        ),
                      )
                    : Text(
                        'Simpan Perubahan',
                        style: LbText.heading(
                          15,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
