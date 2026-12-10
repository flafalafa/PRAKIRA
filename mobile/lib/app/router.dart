import 'package:flutter/material.dart';
import '../features/auth/presentation/screens/splash_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/register_screen.dart';
import '../features/auth/presentation/screens/verify_email_screen.dart';
import '../features/auth/presentation/screens/forgot_password_screen.dart';
import '../features/auth/presentation/screens/reset_password_screen.dart';
import '../features/main/presentation/screens/main_navigation_screen.dart';
import '../features/areas/presentation/screens/area_selection_screen.dart';
import '../features/outdoor/presentation/pages/outdoor_hub_page.dart';
import '../features/outdoor/presentation/pages/rain_window_picker_page.dart';
import '../features/outdoor/presentation/pages/rain_window_result_page.dart';

class AppRouter {
  static const String splashRoute = '/';
  static const String loginRoute = '/login';
  static const String registerRoute = '/register';
  static const String verifyEmailRoute = '/verify-email';
  static const String forgotPasswordRoute = '/forgot-password';
  static const String resetPasswordRoute = '/reset-password';
  static const String dashboardRoute = '/dashboard';
  static const String showcaseRoute = '/showcase';

  static const String homeRoute = '/home';
  static const String areasRoute = '/areas';
  static const String predictionsRoute = '/predictions';
  static const String alertsRoute = '/alerts';
  static const String notificationsRoute = '/notifications';
  static const String settingsRoute = '/settings';
  static const String outdoorHubRoute = '/outdoor';
  static const String outdoorRainWindowRoute = '/outdoor/rain-window';
  static const String outdoorRainWindowResultRoute =
      '/outdoor/rain-window/result';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splashRoute:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case loginRoute:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case registerRoute:
        return MaterialPageRoute(builder: (_) => const RegisterScreen());
      case verifyEmailRoute:
        final email = settings.arguments as String? ?? '';
        return MaterialPageRoute(
          builder: (_) => VerifyEmailScreen(email: email),
        );
      case forgotPasswordRoute:
        return MaterialPageRoute(builder: (_) => const ForgotPasswordScreen());
      case resetPasswordRoute:
        final email = settings.arguments as String? ?? '';
        return MaterialPageRoute(
          builder: (_) => ResetPasswordScreen(email: email),
        );
      case dashboardRoute:
      case homeRoute:
        return MaterialPageRoute(builder: (_) => const MainNavigationScreen());
      case areasRoute:
        return MaterialPageRoute(builder: (_) => const AreaSelectionScreen());
      case predictionsRoute:
        return MaterialPageRoute(
            builder: (_) => const PlaceholderScreen(title: 'Predictions'));
      case alertsRoute:
        return MaterialPageRoute(
            builder: (_) => const PlaceholderScreen(title: 'Alerts'));
      case notificationsRoute:
        return MaterialPageRoute(
            builder: (_) => const PlaceholderScreen(title: 'Notifications'));
      case settingsRoute:
        return MaterialPageRoute(
            builder: (_) => const PlaceholderScreen(title: 'Settings'));
      case outdoorHubRoute:
        return MaterialPageRoute(builder: (_) => const OutdoorHubPage());
      case outdoorRainWindowRoute:
        return MaterialPageRoute(
          builder: (_) => const RainWindowPickerPage(),
        );
      case outdoorRainWindowResultRoute:
        final args = settings.arguments as RainWindowResultArgs?;
        if (args == null) {
          return MaterialPageRoute(builder: (_) => const OutdoorHubPage());
        }
        return MaterialPageRoute(
          builder: (_) => RainWindowResultPage(args: args),
        );
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(child: Text('No route defined for ${settings.name}')),
          ),
        );
    }
  }
}

class PlaceholderScreen extends StatelessWidget {
  final String title;
  const PlaceholderScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text('Screen: $title\nArchitecture Foundation')),
    );
  }
}
