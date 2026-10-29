import 'package:flutter/material.dart';
import '../../../../core/di/service_locator.dart';

class DashboardHeader extends StatelessWidget {
  const DashboardHeader({super.key});

  String _getTimeGreeting(DateTime now) {
    final double timeVal = now.hour + (now.minute / 60.0);
    if (timeVal >= 5.0 && timeVal < 11.0) return 'Selamat pagi,';
    if (timeVal >= 11.0 && timeVal < 15.0) return 'Selamat siang,';
    if (timeVal >= 15.0 && timeVal < 18.5) return 'Selamat sore,';
    return 'Selamat malam,';
  }

  IconData _getGreetingIcon(DateTime now) {
    final double timeVal = now.hour + (now.minute / 60.0);
    if (timeVal >= 5.0 && timeVal < 11.0) return Icons.wb_sunny_rounded;
    if (timeVal >= 11.0 && timeVal < 15.0) return Icons.wb_sunny_outlined;
    if (timeVal >= 15.0 && timeVal < 18.5) return Icons.wb_twilight_rounded;
    return Icons.nightlight_round;
  }

  Color _getGreetingIconColor(DateTime now) {
    final double timeVal = now.hour + (now.minute / 60.0);
    if (timeVal >= 5.0 && timeVal < 15.0) return const Color(0xFFF59E0B);
    if (timeVal >= 15.0 && timeVal < 18.5) return const Color(0xFFF97316);
    return const Color(0xFF6366F1);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final greeting = _getTimeGreeting(now);
    final iconData = _getGreetingIcon(now);
    final iconColor = _getGreetingIconColor(now);
    final userName = ServiceLocator.instance.sessionManager.userName;

    return Container(
      padding: const EdgeInsets.fromLTRB(20.0, 14.0, 20.0, 14.0),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(iconData, size: 14, color: iconColor),
                    const SizedBox(width: 5),
                    Text(
                      greeting,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        userName.isNotEmpty ? userName : 'Pengguna',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text('👋', style: TextStyle(fontSize: 18)),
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
