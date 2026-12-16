import 'package:flutter/material.dart';
import '../../../../core/tema/tema_lb.dart';
import '../model_hasil_pembayaran.dart';

/// Kartu putih berisi nomor pesanan, metode pembayaran, dan rincian yang bisa dibuka-tutup.
class KartuRincianPembayaran extends StatefulWidget {
  final HasilPembayaranData data;

  const KartuRincianPembayaran({
    super.key,
    required this.data,
  });

  @override
  State<KartuRincianPembayaran> createState() => _KartuRincianPembayaranState();
}

class _KartuRincianPembayaranState extends State<KartuRincianPembayaran> {
  bool _terbuka = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BarisInfoKartu(label: 'No. pesanan', nilai: d.kode, bold: true),
          const SizedBox(height: 12),
          _BarisInfoKartu(
            label: 'Metode pembayaran',
            nilai: d.metodeLabel,
            bold: true,
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: LbColors.border),
          const SizedBox(height: 6),
          InkWell(
            onTap: () => setState(() => _terbuka = !_terbuka),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Rincian pembayaran',
                      style: LbText.heading(
                        14.5,
                        weight: FontWeight.w700,
                        color: LbColors.forest,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _terbuka ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: LbColors.forest,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final item in d.items) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            '${item.nama} (${item.qty}x ${formatRupiahPembayaran(item.hargaSatuan)})',
                            style: LbText.body(
                              13,
                              weight: FontWeight.w600,
                              color: LbColors.textGrey,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          formatRupiahPembayaran(item.subtotal),
                          style: LbText.body(
                            13,
                            weight: FontWeight.w700,
                            color: LbColors.forest,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (d.biayaLayanan > 0) ...[
                    _BarisInfoKartu(
                      label: 'Biaya layanan',
                      nilai: formatRupiahPembayaran(d.biayaLayanan),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (d.potonganVoucher > 0) ...[
                    _BarisInfoKartu(
                      label: 'Potongan voucher',
                      nilai: '-${formatRupiahPembayaran(d.potonganVoucher)}',
                      nilaiColor: LbColors.sageDeep,
                      bold: true,
                    ),
                    const SizedBox(height: 8),
                  ],
                  const Divider(height: 16, color: LbColors.border),
                  _BarisInfoKartu(
                    label: 'Total',
                    nilai: formatRupiahPembayaran(d.total),
                    bold: true,
                    fontSize: 15,
                  ),
                ],
              ),
            ),
            crossFadeState:
                _terbuka ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 260),
            sizeCurve: Curves.easeOutCubic,
          ),
        ],
      ),
    );
  }
}

class _BarisInfoKartu extends StatelessWidget {
  final String label;
  final String nilai;
  final bool bold;
  final Color? nilaiColor;
  final double fontSize;

  const _BarisInfoKartu({
    required this.label,
    required this.nilai,
    this.bold = false,
    this.nilaiColor,
    this.fontSize = 13.5,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: LbText.body(
            fontSize,
            weight: bold ? FontWeight.w600 : FontWeight.w500,
            color: LbColors.textGrey,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            nilai,
            textAlign: TextAlign.end,
            style: LbText.body(
              fontSize,
              weight: bold ? FontWeight.w800 : FontWeight.w700,
              color: nilaiColor ?? LbColors.forest,
            ),
          ),
        ),
      ],
    );
  }
}
