import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/tema/tema_lb.dart';
import 'kartu_nilai.dart';

/// Bagian "Foto Ulasan (Opsional)": maksimal 1 foto dengan tata letak ringkas.
class KartuFotoUlasan extends StatelessWidget {
  final List<XFile> foto;
  final VoidCallback onTambah;
  final ValueChanged<int> onHapus;

  const KartuFotoUlasan({
    super.key,
    required this.foto,
    required this.onTambah,
    required this.onHapus,
  });

  static const maks = 1;
  static const _ukuran = 84.0;

  @override
  Widget build(BuildContext context) {
    return KartuNilai(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Foto Ulasan (Opsional)',
            style: LbText.heading(15,
                weight: FontWeight.w700, color: LbColors.forest),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (foto.isNotEmpty)
                _FotoMini(
                  key: ValueKey(foto.first.path),
                  file: foto.first,
                  onHapus: () => onHapus(0),
                )
              else
                _tombolTambah(),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Maks. $maks foto (${foto.length}/$maks) • Format JPG, PNG, atau WEBP maks. 2 MB.',
                  style: LbText.body(12,
                      color: LbColors.textGrey, height: 1.4),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tombolTambah() => GestureDetector(
        onTap: onTambah,
        child: Container(
          width: _ukuran,
          height: _ukuran,
          decoration: BoxDecoration(
            color: const Color(0xFFF6F5F0),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFFCFCBC0),
              width: 1.2,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_a_photo_outlined,
                  size: 24, color: Color(0xFF5F685E)),
              const SizedBox(height: 5),
              Text(
                'Unggah Foto',
                style: LbText.heading(11,
                    weight: FontWeight.w600, color: LbColors.forest),
              ),
            ],
          ),
        ),
      );
}

class _FotoMini extends StatefulWidget {
  final XFile file;
  final VoidCallback onHapus;

  const _FotoMini({super.key, required this.file, required this.onHapus});

  @override
  State<_FotoMini> createState() => _FotoMiniState();
}

class _FotoMiniState extends State<_FotoMini> {
  // readAsBytes dipakai supaya preview jalan di Chrome (web) maupun HP.
  late final Future<Uint8List> _bytes = widget.file.readAsBytes();

  @override
  Widget build(BuildContext context) {
    const u = KartuFotoUlasan._ukuran;
    return SizedBox(
      width: u,
      height: u,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: FutureBuilder<Uint8List>(
                future: _bytes,
                builder: (_, s) => s.hasData
                    ? Image.memory(s.data!, fit: BoxFit.cover)
                    : Container(color: LbColors.offWhite),
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: widget.onHapus,
              child: Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: Color(0xCC1F2A1F),
                  shape: BoxShape.circle,
                ),
                child:
                    const Icon(Icons.close_rounded, size: 15, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
