import 'package:flutter/material.dart';
import '../../../../core/di/service_locator.dart';
import '../models/greeting_period.dart';
import 'rain_effect_overlay.dart';

class DashboardHeader extends StatelessWidget {
  final Widget? locationBar;
  final Map<String, String>? remoteBannerUrls;
  final bool isRainy;
  final VoidCallback? onToggleRain;

  const DashboardHeader({
    super.key,
    this.locationBar,
    this.remoteBannerUrls,
    this.isRainy = false,
    this.onToggleRain,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final period = GreetingPeriod.fromDateTime(now);
    final remoteUrl = period.getRemoteUrl(remoteBannerUrls);
    final rawName = ServiceLocator.instance.sessionManager.userName;
    final userName = rawName.trim().isNotEmpty ? rawName.trim() : 'Warga PRAKIRA';

    final mediaQuery = MediaQuery.of(context);
    final topInset = mediaQuery.padding.top;
    final screenWidth = mediaQuery.size.width;

    // Strict 390x370 aspect ratio scaling based on device width
    final bannerHeight = screenWidth * (370.0 / 390.0);
    // Calculated spacer so the location card gracefully overlaps the bottom hill/lake area
    final spacerHeight = (bannerHeight - topInset - 16.0 - 58.0 - 38.0).clamp(110.0, 240.0);

    final assetPath = period.getAssetPath(isRainy: isRainy);
    debugPrint('🖼️ [DashboardHeader] remoteUrl=$remoteUrl, assetPath=$assetPath, isRainy=$isRainy');

    return Container(
      width: double.infinity,
      color: Colors.transparent,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 1. Full-bleed Background Banner Image (390x370 proportion)
          SizedBox(
            width: screenWidth,
            height: bannerHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Base Landscape Banner (Pagi/Siang/Sore/Malam or Rainy Placeholder)
                Image.asset(
                  assetPath,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (context, error, stackTrace) {
                    debugPrint('🚨 [DashboardHeader] Image.asset ERROR: $error, stackTrace: $stackTrace');
                    return Container(
                      color: const Color(0xFFEF4444),
                      child: Center(
                        child: Text(
                          'Error: $error',
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                    );
                  },
                ),

                // Top soft ambient gradient scrim to ensure text readability on all skies
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: isRainy ? 0.40 : 0.25),
                        Colors.transparent,
                        Colors.transparent,
                        Colors.white.withValues(alpha: 0.60),
                      ],
                      stops: const [0.0, 0.30, 0.75, 1.0],
                    ),
                  ),
                ),

                // Live GPU Rain Animation Overlay (Active when weather is rainy)
                if (isRainy)
                  RainEffectOverlay(
                    width: screenWidth,
                    height: bannerHeight,
                    dropCount: 55,
                  ),
              ],
            ),
          ),

          // 2. Foreground Greeting & Location Card
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Greeting Section (Top Left over sky)
              Padding(
                padding: EdgeInsets.fromLTRB(24.0, topInset + 16.0, 24.0, 0.0),
                child: GestureDetector(
                  onTap: onToggleRain,
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isRainy ? Icons.water_drop_rounded : period.icon,
                            size: 16,
                            color: isRainy ? const Color(0xFF67E8F9) : period.iconColor,
                            shadows: const [
                              Shadow(
                                color: Color(0x66000000),
                                blurRadius: 6,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                          const SizedBox(width: 6),
                          Text(
                            period.greetingText,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.95),
                              letterSpacing: -0.2,
                              shadows: const [
                                Shadow(
                                  color: Color(0x66000000),
                                  blurRadius: 8,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: screenWidth * 0.80),
                        child: Text(
                          '$userName 👋',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.4,
                            shadows: [
                              Shadow(
                                color: Color(0x77000000),
                                blurRadius: 10,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Spacer to allow landscape view (hills, house, lake) to be fully enjoyed
              SizedBox(height: spacerHeight),

              // Location Bar (Overlapping gracefully at the bottom)
              if (locationBar != null)
                locationBar!
              else
                const SizedBox(height: 12),
            ],
          ),
        ],
      ),
    );
  }
}
