import 'package:flutter/material.dart';

/// Mandatory attribution pill rendered on FloodMapScreen whenever RainViewer radar overlay is visible (O-14).
class RadarOverlayAttributionPill extends StatelessWidget {
  final String attribution;

  const RadarOverlayAttributionPill({
    super.key,
    this.attribution = 'Weather data by RainViewer',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140F172A),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.radar_rounded, size: 13, color: Color(0xFF0284C7)),
          const SizedBox(width: 5),
          Text(
            attribution,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}
