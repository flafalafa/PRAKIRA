import 'package:flutter/material.dart';
import '../../../../core/di/service_locator.dart';
import '../models/greeting_period.dart';

class DashboardHeader extends StatelessWidget {
  final Widget? locationBar;
  final Map<String, String>? remoteBannerUrls;

  const DashboardHeader({
    super.key,
    this.locationBar,
    this.remoteBannerUrls,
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

    // Golden proportion matching user reference:
    // Banner reaches top: 0 (behind status bar for edge-to-edge feel).
    // Arches sit gracefully visible right above the location card,
    // and the river water slips seamlessly behind the card.
    final bannerHeight = topInset + 104.0;

    return Container(
      width: double.infinity,
      color: Colors.transparent,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 1. Dynamic Landscape Banner (Full width reaching edge-to-edge)
          Positioned(
            top: 0,
            right: 0,
            child: SizedBox(
              width: screenWidth,
              height: bannerHeight,
              child: ShaderMask(
                // Left fade: extended generously to the right (stops at 0.48 - 0.68)
                // so long user names (e.g. 20-30 characters) are 100% protected on pure white
                // and never clash with high-contrast background artwork like the setting sun or buildings.
                shaderCallback: (rect) {
                  return const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      Colors.white,
                      Colors.white,
                    ],
                    stops: [0.0, 0.48, 0.68, 1.0],
                  ).createShader(rect);
                },
                blendMode: BlendMode.dstIn,
                child: ShaderMask(
                  // Bottom fade: melts river water softly into background
                  shaderCallback: (rect) {
                    return const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white,
                        Colors.white,
                        Colors.transparent,
                      ],
                      stops: [0.0, 0.78, 1.0],
                    ).createShader(rect);
                  },
                  blendMode: BlendMode.dstIn,
                  child: remoteUrl != null && remoteUrl.isNotEmpty
                      ? Image.network(
                          remoteUrl,
                          fit: BoxFit.cover,
                          alignment: Alignment.topRight,
                          errorBuilder: (context, error, stackTrace) => Image.asset(
                            period.assetPath,
                            fit: BoxFit.cover,
                            alignment: Alignment.topRight,
                          ),
                        )
                      : Image.asset(
                          period.assetPath,
                          fit: BoxFit.cover,
                          alignment: Alignment.topRight,
                          errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                        ),
                ),
              ),
            ),
          ),

          // 2. Foreground content: Greeting + User Name + Overlapping Location Card
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Greeting section
              Padding(
                padding: EdgeInsets.fromLTRB(20.0, topInset + 6.0, 20.0, 0.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Top row: Sun/Weather icon + Greeting text
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          period.icon,
                          size: 18,
                          color: period.iconColor,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          period.greetingText,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // User Name + Waving Hand Emoji (constrained within the protected white zone)
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: screenWidth * 0.58),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text('👋', style: TextStyle(fontSize: 22)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Spacing so the location card gracefully overlaps the lower river/bridge of the banner
              const SizedBox(height: 14),

              // Overlapping Location Bar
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
