import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../app/router.dart';
import '../controllers/auth_controller.dart';
import '../../../../app/theme/app_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  static const String _installInitializedKey = 'prakira_install_initialized_v1';

  Future<void> _checkSession() async {
    try {
      // Add a slight delay for smooth visual transition
      await Future.delayed(const Duration(milliseconds: 1000));

      // Guard against stale Android Keystore entries surviving an uninstall/reinstall
      try {
        final prefs = await SharedPreferences.getInstance();
        final isInitialized = prefs.getBool(_installInitializedKey) ?? false;
        if (!isInitialized) {
          await ServiceLocator.instance.sessionManager.clearSession();
          await prefs.setBool(_installInitializedKey, true);
        }
      } catch (e) {
        debugPrint('⚠️ SplashScreen install guard check failed: $e');
      }

      final authController = ServiceLocator.instance.authController;
      await authController.restoreSession().timeout(
        const Duration(seconds: 3),
        onTimeout: () {
          debugPrint('⚠️ SplashScreen: restoreSession timed out, navigating to login');
        },
      );

      if (!mounted) return;

      if (authController.status == AuthStatus.authenticated) {
        Navigator.pushReplacementNamed(context, AppRouter.dashboardRoute);
      } else {
        Navigator.pushReplacementNamed(context, AppRouter.loginRoute);
      }
    } catch (e) {
      debugPrint('⚠️ SplashScreen checkSession caught error: $e. Proceeding to login.');
      if (mounted) {
        Navigator.pushReplacementNamed(context, AppRouter.loginRoute);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.blue500,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 20,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Image.asset(
                  'assets/images/prakira_logo.png',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.water_drop,
                    size: 80,
                    color: AppColors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'PRAKIRA',
              style: TextStyle(
                color: AppColors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
                letterSpacing: 2.0,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sistem Prediksi & Peringatan Dini Banjir',
              style: TextStyle(
                color: AppColors.white.withValues(alpha: 0.85),
                fontSize: 14,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 48),
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.white),
            ),
            const SizedBox(height: 28),
            Text(
              '${AppConstants.appName} ${AppConstants.appVersion}',
              style: TextStyle(
                color: AppColors.white.withValues(alpha: 0.65),
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
