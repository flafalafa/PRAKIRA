import 'package:flutter/material.dart';
import '../models/greeting_period.dart';

class TimeAwareGreetingHeader extends StatelessWidget {
  final String userName;
  final Map<String, String>? remoteBannerUrls;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onGpsTap;
  final bool isGpsActive;

  const TimeAwareGreetingHeader({
    super.key,
    required this.userName,
    this.remoteBannerUrls,
    this.onNotificationTap,
    this.onGpsTap,
    this.isGpsActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final period = GreetingPeriod.fromDateTime(now);
    final remoteUrl = period.getRemoteUrl(remoteBannerUrls);

    // Format display name
    final displayName = userName.trim().isEmpty ? 'Warga PRAKIRA' : userName.trim();

    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20.0, 12.0, 0.0, 8.0),
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          // 1. Dynamic Banner (Right side with smooth fade-in gradient masking)
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            child: SizedBox(
              width: MediaQuery.of(context).size.width * 0.58,
              child: ShaderMask(
                shaderCallback: (rect) {
                  return const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.transparent,
                      Colors.white,
                      Colors.white,
                    ],
                    stops: [0.0, 0.35, 1.0],
                  ).createShader(rect);
                },
                blendMode: BlendMode.dstIn,
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(24),
                  ),
                  child: remoteUrl != null && remoteUrl.isNotEmpty
                      ? Image.network(
                          remoteUrl,
                          fit: BoxFit.cover,
                          alignment: Alignment.centerRight,
                          errorBuilder: (context, error, stackTrace) => Image.asset(
                            period.assetPath,
                            fit: BoxFit.cover,
                            alignment: Alignment.centerRight,
                          ),
                        )
                      : Image.asset(
                          period.assetPath,
                          fit: BoxFit.cover,
                          alignment: Alignment.centerRight,
                          errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                        ),
                ),
              ),
            ),
          ),

          // 2. Greeting Content (Left side, foreground)
          Padding(
            padding: const EdgeInsets.only(right: 120.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top row: Weather/Time Icon + Greeting Text
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      period.icon,
                      size: 16,
                      color: period.iconColor,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      period.greetingText,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),

                // Name + Waving Hand Emoji
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      '👋',
                      style: TextStyle(fontSize: 20),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

