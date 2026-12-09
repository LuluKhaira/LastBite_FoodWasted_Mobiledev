import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/config/api_config.dart';
import '../../../../core/tema/tema_lb.dart';
import 'gambar_jaringan.dart';

/// Membuka gambar dalam dialog layar penuh dengan dukungan zoom (pinch-to-zoom).
void bukaGambarPenuh(BuildContext context, String url) {
  final resolved = ApiConfig.resolveImageUrl(url);
  if (resolved.isEmpty) return;

  showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.9),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.zero,
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: LbNetImage(url: resolved, fit: BoxFit.contain),
                ),
              ),
            ),
          ),
          Positioned(
            top: 40,
            right: 16,
            child: Material(
              color: Colors.black.withValues(alpha: 0.55),
              shape: const CircleBorder(),
              child: IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Thumbnail / pratinjau Sertifikat Halal (gambar atau PDF) pada halaman Detail Toko.
class PratinjauSertifikatHalal extends StatelessWidget {
  final bool ada;
  final String tipe; // 'gambar' | 'pdf'
  final String url;

  const PratinjauSertifikatHalal({
    super.key,
    required this.ada,
    required this.tipe,
    required this.url,
  });

  Future<void> _bukaPdf(BuildContext context, String resolvedUrl) async {
    final uri = Uri.tryParse(resolvedUrl);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat membuka file sertifikat halal'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolved = ApiConfig.resolveImageUrl(url);
    if (!ada || resolved.isEmpty) {
      return Text(
        'Belum ada sertifikat halal',
        textAlign: TextAlign.right,
        style: LbText.body(13),
      );
    }

    if (tipe == 'pdf') {
      return InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _bukaPdf(context, resolved),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: LbColors.sageLight,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: LbColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.picture_as_pdf_rounded,
                  size: 18, color: LbColors.sageDeep),
              const SizedBox(width: 6),
              Text(
                'Lihat PDF',
                style: LbText.heading(
                  12.5,
                  weight: FontWeight.w600,
                  color: LbColors.sageDeep,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => bukaGambarPenuh(context, resolved),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                border: Border.all(color: LbColors.border),
                borderRadius: BorderRadius.circular(8),
              ),
              child: LbNetImage(
                url: resolved,
                fallbackIcon: Icons.verified_outlined,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right_rounded,
              size: 18, color: LbColors.textGrey),
        ],
      ),
    );
  }
}
