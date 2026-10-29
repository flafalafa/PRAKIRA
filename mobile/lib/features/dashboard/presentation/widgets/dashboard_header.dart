import 'package:flutter/material.dart';
import '../../../../core/di/service_locator.dart';
import '../models/greeting_period.dart';

class DashboardHeader extends StatelessWidget {
  final Map<String, String>? remoteBannerUrls;

  const DashboardHeader({
    super.key,
    this.remoteBannerUrls,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final period = GreetingPeriod.fromDateTime(now);
    final remoteUrl = period.getRemoteUrl(remoteBannerUrls);
    final rawName = ServiceLocator.instance.sessionManager.userName;
    final userName = rawName.trim().isNotEmpty ? rawName.trim() : 'Warga PRAKIRA';

    final screenWidth = MediaQuery.of(context).size.width;
    final bannerWidth = screenWidth * 0.58;

    return Container(
      width: double.infinity,
      color: Colors.white,
      height: 98,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 1. Dynamic Banner (Right side with seamless gradient fade-in)
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            child: SizedBox(
              width: bannerWidth,
              height: double.infinity,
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
                    stops: [0.0, 0.40, 1.0],
                  ).createShader(rect);
                },
                blendMode: BlendMode.dstIn,
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(20),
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
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20.0, 14.0, 20.0, 10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Top row: Weather/Time Icon + Greeting Text
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        period.icon,
                        size: 15,
                        color: period.iconColor,
                      ),
                      const SizedBox(width: 5),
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
                  const SizedBox(height: 3),

                  // Name + Waving Hand Emoji
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: screenWidth * 0.50),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            userName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Text('👋', style: TextStyle(fontSize: 18)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
