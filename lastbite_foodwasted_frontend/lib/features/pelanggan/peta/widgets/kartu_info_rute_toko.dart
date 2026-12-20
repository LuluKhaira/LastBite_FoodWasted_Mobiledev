import 'package:flutter/material.dart';
import '../../../../core/tema/tema_lb.dart';
import '../../../../services/osm_service.dart';
import '../model_rute_pesanan.dart';

/// Kartu informasi di bagian bawah layar peta pengarah pesanan.
class KartuInfoRuteToko extends StatelessWidget {
  final DataRutePesanan pesanan;
  final OsmRouteResult? rute;
  final bool loadingRute;
  final String? pesanErrorRute;
  final VoidCallback onCobaLagiRute;
  final VoidCallback onBukaMapsEksternal;

  const KartuInfoRuteToko({
    super.key,
    required this.pesanan,
    this.rute,
    required this.loadingRute,
    this.pesanErrorRute,
    required this.onCobaLagiRute,
    required this.onBukaMapsEksternal,
  });

  @override
  Widget build(BuildContext context) {
    final jarakTeks = rute != null
        ? OsmService.formatJarak(rute!.distanceMeters.round())
        : '-';
    final durasiTeks = rute != null
        ? OsmService.formatDurasiJalan(rute!.durationSeconds.round())
        : 'Menghitung...';

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: LbColors.sageLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Pesanan #${pesanan.kode}',
                    style: LbText.body(
                      11.5,
                      weight: FontWeight.w800,
                      color: LbColors.forest,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: LbColors.peachLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: LbColors.peachDeep,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        pesanan.batasAmbilLabel,
                        style: LbText.body(
                          11.5,
                          weight: FontWeight.w800,
                          color: LbColors.peachDeep,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              pesanan.namaToko,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LbText.heading(17, weight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.place_outlined,
                  size: 16,
                  color: LbColors.textGrey,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    pesanan.alamat,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: LbText.body(12.5, height: 1.35),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: LbColors.offWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: LbColors.border),
              ),
              child: loadingRute
                  ? Row(
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: LbColors.sageDeep,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Menghitung rute jalan kaki OSRM...',
                          style: LbText.body(
                            12.5,
                            weight: FontWeight.w700,
                            color: LbColors.forest,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: LbColors.sageLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.directions_walk_rounded,
                            color: LbColors.forest,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$jarakTeks • $durasiTeks',
                                style: LbText.heading(
                                  14,
                                  weight: FontWeight.w700,
                                  color: LbColors.forest,
                                ),
                              ),
                              Text(
                                rute?.isFallbackStraightLine == true
                                    ? 'Estimasi jarak langsung (server rute tidak merespons)'
                                    : 'Rute jalan kaki via OpenStreetMap',
                                style: LbText.body(11.5),
                              ),
                            ],
                          ),
                        ),
                        if (rute?.isFallbackStraightLine == true ||
                            pesanErrorRute != null)
                          TextButton(
                            onPressed: onCobaLagiRute,
                            child: Text(
                              'Coba Lagi',
                              style: LbText.heading(
                                12,
                                weight: FontWeight.w700,
                                color: LbColors.sageDeep,
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
            if (pesanErrorRute != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: LbColors.peachDeep,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      pesanErrorRute!,
                      style: LbText.body(
                        11.5,
                        color: LbColors.peachDeep,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: onBukaMapsEksternal,
                icon: const Icon(Icons.map_outlined, size: 18),
                label: Text(
                  'Buka di Aplikasi Peta',
                  style: LbText.heading(
                    13.5,
                    weight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: LbColors.forest,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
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
