import 'package:flutter/material.dart';
import '../../../../core/di/service_locator.dart';
import '../models/greeting_period.dart';
import 'rain_effect_overlay.dart';

class DashboardHeader extends StatelessWidget {
  final Widget? heroCard;
  final Widget? locationBar;
  final Map<String, String>? remoteBannerUrls;
  final bool isRainy;
  final VoidCallback? onToggleRain;

  const DashboardHeader({
    super.key,
    this.heroCard,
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

    // Golden proportion matching "master home": 335dp height on 390dp width
    final bannerHeight = screenWidth * (335.0 / 390.0);
    // Calculated spacer so the unified hero card overlaps ~64dp of the banner bottom
    final spacerHeight = (bannerHeight - 64.0 - (topInset + 14.0 + 50.0)).clamp(90.0, 240.0);

    final assetPath = period.getAssetPath(isRainy: isRainy);

    return Container(
      width: double.infinity,
      color: Colors.transparent,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 1. Full-bleed Background Banner Image with ROUNDED BOTTOM CORNERS (Point 1: Master Home)
          ClipRRect(
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(32.0),
              bottomRight: Radius.circular(32.0),
            ),
            child: SizedBox(
              width: screenWidth,
              height: bannerHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Base Landscape Banner (Pagi/Siang/Sore/Malam or Rainy Placeholder)
                  remoteUrl != null && remoteUrl.isNotEmpty
                      ? Image.network(
                          remoteUrl,
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                          errorBuilder: (context, error, stackTrace) => Image.asset(
                            assetPath,
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                          ),
                        )
                      : Image.asset(
                          assetPath,
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: const Color(0xFF60A5FA),
                          ),
                        ),

                  // Soft ambient top scrim for text readability on high-contrast skies
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: isRainy ? 0.38 : 0.22),
                          Colors.transparent,
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.35, 1.0],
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
          ),

          // 2. Foreground Greeting & Unified Overlapping Hero Card
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Greeting Section (Top Left over sky)
              Padding(
                padding: EdgeInsets.fromLTRB(20.0, topInset + 14.0, 20.0, 0.0),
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
                              fontSize: 14.5,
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
                            fontSize: 22,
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

              // Unified Hero Card (Overlaps the bottom of the banner seamlessly)
              if (heroCard != null)
                heroCard!
              else if (locationBar != null)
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
