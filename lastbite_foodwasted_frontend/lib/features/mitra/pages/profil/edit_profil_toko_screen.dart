import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lastbite_foodwasted_mobiledev/core/config/api_config.dart';
import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';
import 'package:lastbite_foodwasted_mobiledev/services/api_service.dart';
import 'widgets/profil_ui.dart';

class EditProfilTokoScreen extends StatefulWidget {
  final String namaToko;
  final String alamat;
  final String deskripsi;
  final String phoneNumber;
  final String? fotoUrl;

  const EditProfilTokoScreen({
    super.key,
    required this.namaToko,
    required this.alamat,
    this.deskripsi = '',
    required this.phoneNumber,
    this.fotoUrl,
  });

  @override
  State<EditProfilTokoScreen> createState() => _EditProfilTokoScreenState();
}

class _EditProfilTokoScreenState extends State<EditProfilTokoScreen> {
  final _form = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final TextEditingController _nama;
  late final TextEditingController _alamat;
  late final TextEditingController _telepon;
  late final TextEditingController _deskripsi;
  bool _menyimpan = false;

  Uint8List? _fotoBytes;
  String? _fotoNama;
  String? _fotoLamaUrl;
  bool _hapusFoto = false;

  @override
  void initState() {
    super.initState();
    _nama = TextEditingController(text: widget.namaToko);
    _alamat = TextEditingController(text: widget.alamat);
    _telepon = TextEditingController(text: widget.phoneNumber);
    _deskripsi = TextEditingController(text: widget.deskripsi);
    final url = ApiConfig.resolveImageUrl(widget.fotoUrl);
    _fotoLamaUrl = url.isNotEmpty ? url : null;
  }

  @override
  void dispose() {
    _nama.dispose();
    _alamat.dispose();
    _telepon.dispose();
    _deskripsi.dispose();
    super.dispose();
  }

  bool get _adaFotoTampil =>
      _fotoBytes != null || (!_hapusFoto && (_fotoLamaUrl?.isNotEmpty ?? false));

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> _pilihSumberFoto() async {
    if (_menyimpan) return;

    // Di Web & Desktop, langsung buka pemilih file/galeri agar user gesture
    // browser tidak terblokir dan tidak memanggil kamera tanpa delegate.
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
              Text(
                'Ubah Foto Profil Toko',
                style: AppColors.heading(fontSize: 16),
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: AppColors.hijauMuda,
                  child: Icon(Icons.photo_library_outlined, color: AppColors.textDark),
                ),
                title: Text('Pilih dari Galeri', style: AppColors.body(fontSize: 14, fontWeight: FontWeight.w700)),
                onTap: () => Navigator.pop(ctx, 'galeri'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: AppColors.hijauMuda,
                  child: Icon(Icons.photo_camera_outlined, color: AppColors.textDark),
                ),
                title: Text('Ambil Foto dari Kamera', style: AppColors.body(fontSize: 14, fontWeight: FontWeight.w700)),
                onTap: () => Navigator.pop(ctx, 'kamera'),
              ),
              if (_adaFotoTampil)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.merahMuda,
                    child: Icon(Icons.delete_outline_rounded, color: AppColors.merah),
                  ),
                  title: Text(
                    'Hapus Foto Profil',
                    style: AppColors.body(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.merah,
                    ),
                  ),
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

    await _ambilGambar(
      aksi == 'kamera' ? ImageSource.camera : ImageSource.gallery,
    );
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
      XFile? picked;
      try {
        picked = await _picker.pickImage(
          source: source,
          imageQuality: 82,
          maxWidth: 1024,
        );
      } catch (_) {
        // Fallback tanpa kompresi jika browser/perangkat menolak opsi resize
        picked = await _picker.pickImage(source: source);
      }
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.lengthInBytes > 4 * 1024 * 1024) {
        profilSnack(context, 'Ukuran foto maksimal 4 MB', error: true);
        return;
      }
      setState(() {
        _fotoBytes = bytes;
        _fotoNama = picked!.name.isEmpty ? 'profil.jpg' : picked.name;
        _hapusFoto = false;
      });
    } catch (e) {
      debugPrint('Gagal memilih foto profil: $e');
      if (mounted) {
        profilSnack(
          context,
          'Tidak bisa membuka pemilih gambar ($e)',
          error: true,
        );
      }
    }
  }

  Future<void> _simpan() async {
    if (_menyimpan || !(_form.currentState?.validate() ?? false)) return;

    setState(() => _menyimpan = true);
    final res = await ApiService.updateProfilToko(
      phoneNumber: widget.phoneNumber,
      nama: _nama.text.trim(),
      alamat: _alamat.text.trim(),
      deskripsi: _deskripsi.text.trim(),
      fotoBytes: _fotoBytes,
      fotoNama: _fotoNama,
      hapusFoto: _hapusFoto,
    );
    if (!mounted) return;
    setState(() => _menyimpan = false);

    if (res['ok'] == true) {
      final data = res['data'] is Map ? Map<String, dynamic>.from(res['data']) : const <String, dynamic>{};
      final rawFoto = data['foto_profil'];
      final resolvedFoto = ApiConfig.resolveImageUrl(rawFoto);
      profilSnack(context, '${res['message'] ?? 'Profil toko diperbarui'}');
      Navigator.pop<Map<String, String>>(context, {
        'nama': _nama.text.trim(),
        'alamat': _alamat.text.trim(),
        'deskripsi': _deskripsi.text.trim(),
        'foto_profil': _hapusFoto ? '' : resolvedFoto,
      });
    } else {
      profilSnack(
        context,
        '${res['message'] ?? 'Gagal memperbarui profil toko.'}',
        error: true,
      );
    }
  }

  Widget _jarak(Widget w) =>
      Padding(padding: const EdgeInsets.only(bottom: 14), child: w);

  Widget _buildAvatarPreview() {
    Widget isi;
    if (_fotoBytes != null) {
      isi = Image.memory(
        _fotoBytes!,
        width: 88,
        height: 88,
        fit: BoxFit.cover,
      );
    } else if (!_hapusFoto && _fotoLamaUrl != null && _fotoLamaUrl!.isNotEmpty) {
      isi = Image.network(
        _fotoLamaUrl!,
        width: 88,
        height: 88,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(
          Icons.storefront_rounded,
          size: 42,
          color: AppColors.textDark,
        ),
      );
    } else {
      isi = const Icon(
        Icons.storefront_rounded,
        size: 42,
        color: AppColors.textDark,
      );
    }

    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: _pilihSumberFoto,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: ProfilUI.border),
                  ),
                  child: CircleAvatar(
                    radius: 44,
                    backgroundColor: AppColors.hijauMuda,
                    child: ClipOval(
                      child: SizedBox(
                        width: 88,
                        height: 88,
                        child: Center(child: isi),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      size: 16,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _pilihSumberFoto,
            child: Text(
              'Ketuk untuk ubah foto toko',
              style: AppColors.body(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: ProfilUI.textSoft,
              ),
            ),
          ),
          if (_adaFotoTampil && !_isMobilePlatform) ...[
            const SizedBox(height: 4),
            GestureDetector(
              onTap: _tandaiHapusFoto,
              child: Text(
                'Hapus foto',
                style: AppColors.body(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.merah,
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
    return ProfilSubScaffold(
      title: 'Edit Profil Toko',
      bottom: ProfilButton(
        label: 'Simpan Perubahan',
        icon: Icons.check_rounded,
        loading: _menyimpan,
        onPressed: _simpan,
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildAvatarPreview(),
            const SizedBox(height: 20),
            _jarak(
              TextFormField(
                controller: _nama,
                textCapitalization: TextCapitalization.words,
                style: AppColors.body(fontSize: 15, fontWeight: FontWeight.w700),
                decoration: profilInput(
                  label: 'Nama toko',
                  icon: Icons.storefront_outlined,
                ),
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return 'Nama toko wajib diisi';
                  if (t.length < 2) return 'Minimal 2 karakter';
                  return null;
                },
              ),
            ),
            _jarak(
              TextFormField(
                controller: _alamat,
                maxLines: 2,
                style: AppColors.body(fontSize: 15, fontWeight: FontWeight.w700),
                decoration: profilInput(
                  label: 'Alamat toko',
                  icon: Icons.location_on_outlined,
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Alamat wajib diisi' : null,
              ),
            ),
            _jarak(
              TextFormField(
                controller: _telepon,
                enabled: false,
                style: AppColors.body(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: ProfilUI.textSoft,
                ),
                decoration: profilInput(
                  label: 'Nomor WhatsApp terdaftar',
                  icon: Icons.phone_outlined,
                ),
              ),
            ),
            _jarak(
              TextFormField(
                controller: _deskripsi,
                maxLines: 4,
                maxLength: 200,
                style: AppColors.body(fontSize: 14),
                decoration: profilInput(
                  label: 'Deskripsi toko (opsional)',
                  hint: 'Ceritakan singkat tentang tokomu',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
