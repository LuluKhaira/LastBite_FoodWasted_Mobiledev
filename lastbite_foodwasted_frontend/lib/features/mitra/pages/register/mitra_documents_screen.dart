// ============================================================
// LastBite - Daftar Mitra, Langkah 5 dari 6 (Dokumen Pendukung)
// ============================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/image_upload_helper.dart';
import 'package:lastbite_foodwasted_mobiledev/services/api_service.dart';

import 'mitra_menunggu_verifikasi_screen.dart';

const Color _kBorder = Color(0xFFE9E6E0);
const Color _kTrack = Color(0xFFECE9E4);

class MitraDocumentsScreen extends StatefulWidget {
  final String phoneNumber;

  const MitraDocumentsScreen({super.key, required this.phoneNumber});

  @override
  State<MitraDocumentsScreen> createState() => _MitraDocumentsScreenState();
}

class _MitraDocumentsScreenState extends State<MitraDocumentsScreen> {
  XFile? _ktpFile;
  XFile? _npwpFile;
  XFile? _halalFile;

  bool _setujuSyarat = false;
  bool _isLoading = false;

  String _namaFile(XFile file) {
    final nama = file.name.trim();
    if (nama.isNotEmpty) return nama;
    return file.path.split(RegExp(r'[/\\]')).last;
  }

  Future<void> _ambilDariSumber(
    ImageSource source,
    ValueChanged<XFile> onFileSelected,
  ) async {
    try {
      final pickedFile = await ImageUploadHelper.pickValidatedImage(
        source: source,
        onError: (msg) {
          if (mounted) _showError(msg);
        },
      );
      if (pickedFile == null || !mounted) return;
      setState(() => onFileSelected(pickedFile));
    } catch (e) {
      if (mounted) {
        _showError('Tidak bisa mengambil foto: $e');
      }
    }
  }

  Future<void> _pilihSumberFile(ValueChanged<XFile> onFileSelected) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Pilih Sumber Dokumen',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.camera_alt, color: AppColors.orange),
              title: Text(
                'Kamera',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.pop(sheetCtx);
                _ambilDariSumber(ImageSource.camera, onFileSelected);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library,
                color: AppColors.primary,
              ),
              title: Text(
                'Galeri',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.pop(sheetCtx);
                _ambilDariSumber(ImageSource.gallery, onFileSelected);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selesai() async {
    if (_ktpFile == null) {
      _showError('Foto KTP pemilik usaha wajib diunggah.');
      return;
    }
    if (_npwpFile == null) {
      _showError('Foto NPWP usaha/pribadi wajib diunggah.');
      return;
    }
    if (_halalFile == null) {
      _showError('Foto Sertifikat Halal / pengajuan SEHATI wajib diunggah.');
      return;
    }
    if (!_setujuSyarat) {
      _showError('Kamu harus menyetujui Syarat & Ketentuan dulu.');
      return;
    }

    setState(() => _isLoading = true);

    Map<String, dynamic> res;
    try {
      res = await ApiService.setDocuments(
        phoneNumber: widget.phoneNumber,
        ktpFile: _ktpFile,
        npwpFile: _npwpFile,
        halalFile: _halalFile,
      );
    } catch (e) {
      res = {'success': false, 'message': 'Gagal mengirim dokumen: $e'};
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }

    if (!mounted) return;

    if (res['success'] == true) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => MitraMenungguVerifikasiScreen(
            phoneNumber: widget.phoneNumber,
          ),
        ),
      );
    } else {
      _showError(
        res['message']?.toString() ?? 'Gagal mengunggah dokumen ke server.',
      );
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.nunito(color: Colors.white)),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            const _Header(title: 'Daftar Mitra', subtitle: 'Dokumen Pendukung'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _ProgressBar(
                      step: 5,
                      total: 6,
                      label: 'Dokumen Pendukung',
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Verifikasi Dokumen Usaha',
                      style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Upload dokumen asli untuk memastikan keabsahan toko di LastBite.',
                      style: GoogleFonts.nunito(
                        fontSize: 14.5,
                        height: 1.6,
                        color: AppColors.textSoft,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ---- KTP (wajib) ----
                    _DocumentCard(
                      icon: Icons.badge_outlined,
                      title: 'KTP Pemilik Usaha',
                      requiredLabel: 'Wajib',
                      buttonLabel: _ktpFile == null
                          ? 'Ambil / Pilih Foto KTP'
                          : 'KTP Terpilih (${_namaFile(_ktpFile!)})',
                      helperText: 'Foto KTP asli tampak jelas dan tidak blur',
                      picked: _ktpFile != null,
                      onTap: () => _pilihSumberFile(
                        (file) => setState(() => _ktpFile = file),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          size: 16,
                          color: AppColors.textSoft,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Data KTP dienkripsi & hanya digunakan untuk validasi identitas mitra.',
                            style: GoogleFonts.nunito(
                              fontSize: 13,
                              height: 1.4,
                              color: AppColors.textSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // ---- NPWP (wajib) ----
                    _DocumentCard(
                      icon: Icons.description_outlined,
                      title: 'NPWP Usaha / Pribadi',
                      requiredLabel: 'Wajib',
                      buttonLabel: _npwpFile == null
                          ? 'Upload Foto NPWP'
                          : 'NPWP Terpilih (${_namaFile(_npwpFile!)})',
                      helperText:
                          'Foto NPWP usaha atau pribadi tampak jelas dan tidak blur',
                      picked: _npwpFile != null,
                      onTap: () => _pilihSumberFile(
                        (file) => setState(() => _npwpFile = file),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ---- Sertifikat Halal (wajib) ----
                    _DocumentCard(
                      icon: Icons.verified_outlined,
                      title: 'Sertifikat Halal / Pengajuan SEHATI',
                      requiredLabel: 'Wajib',
                      buttonLabel: _halalFile == null
                          ? 'Upload Dokumen Halal / SEHATI'
                          : 'Halal Terpilih (${_namaFile(_halalFile!)})',
                      helperText:
                          'Foto sertifikat halal atau bukti pendaftaran SEHATI yang jelas',
                      picked: _halalFile != null,
                      onTap: () => _pilihSumberFile(
                        (file) => setState(() => _halalFile = file),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ---- Checkbox syarat & ketentuan ----
                    GestureDetector(
                      onTap: () =>
                          setState(() => _setujuSyarat = !_setujuSyarat),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Checkbox(
                            value: _setujuSyarat,
                            activeColor: AppColors.orange,
                            checkColor: AppColors.textDark,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                            onChanged: (value) =>
                                setState(() => _setujuSyarat = value ?? false),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text.rich(
                                TextSpan(
                                  style: GoogleFonts.nunito(
                                    fontSize: 13.5,
                                    height: 1.5,
                                    color: AppColors.textSoft,
                                  ),
                                  children: [
                                    const TextSpan(text: 'Saya menyetujui '),
                                    TextSpan(
                                      text: 'Syarat & Ketentuan Kemitraan',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                    const TextSpan(text: ' serta '),
                                    TextSpan(
                                      text: 'Kebijakan Privasi',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                    const TextSpan(text: ' LastBite.'),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ---- Bawah ----
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _selesai,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.orange,
                    foregroundColor: AppColors.textDark,
                    disabledBackgroundColor: AppColors.orange.withValues(alpha: 0.6),
                    elevation: 3,
                    shadowColor: AppColors.orange.withValues(alpha: 0.4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: AppColors.textDark,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.check_circle_outline,
                              size: 20,
                              color: AppColors.textDark,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Selesai',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DocumentCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String requiredLabel;
  final String buttonLabel;
  final String helperText;
  final bool picked;
  final VoidCallback onTap;

  const _DocumentCard({
    required this.icon,
    required this.title,
    required this.requiredLabel,
    required this.buttonLabel,
    required this.helperText,
    required this.picked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              Text(
                requiredLabel,
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: picked ? AppColors.orange : _kBorder,
                  width: picked ? 1.5 : 1,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: picked ? AppColors.orange : Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      picked ? Icons.check_circle : icon,
                      color: picked ? AppColors.textDark : AppColors.orange,
                      size: 22,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      buttonLabel,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      helperText,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: AppColors.textSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final int step;
  final int total;
  final String label;

  const _ProgressBar({
    required this.step,
    required this.total,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Langkah $step dari $total',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.orange,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSoft,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(50),
          child: LinearProgressIndicator(
            value: step / total,
            minHeight: 8,
            color: AppColors.primary,
            backgroundColor: _kTrack,
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final String title;
  final String subtitle;

  const _Header({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      color: AppColors.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: GoogleFonts.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textSoft,
            ),
          ),
        ],
      ),
    );
  }
}
