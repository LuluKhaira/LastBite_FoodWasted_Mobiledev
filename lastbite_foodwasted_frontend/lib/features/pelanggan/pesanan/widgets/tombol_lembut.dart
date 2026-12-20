import 'package:flutter/material.dart';
import '../../../../core/tema/tema_lb.dart';

class TombolLembut extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool kuat;

  const TombolLembut({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.kuat = false,
  });

  @override
  Widget build(BuildContext context) {
    final aktif = onTap != null;
    final bg = !aktif
        ? const Color(0xFFF1F0EC)
        : (kuat ? LbColors.sage.withValues(alpha: 0.55) : LbColors.sageLight);
    final fg = aktif ? LbColors.forest : LbColors.textGrey;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LbText.heading(13.5, weight: FontWeight.w600, color: fg),
            ),
          ),
        ]),
      ),
    );
  }
}
