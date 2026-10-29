import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'router.dart';
import '../core/constants/app_constants.dart';
import '../core/di/service_locator.dart';

final GlobalKey<NavigatorState> globalNavigatorKey = GlobalKey<NavigatorState>();

class FloodGuardianApp extends StatefulWidget {
  const FloodGuardianApp({super.key});

  @override
  State<FloodGuardianApp> createState() => _FloodGuardianAppState();
}

class _FloodGuardianAppState extends State<FloodGuardianApp> {
  @override
  void initState() {
    super.initState();
    ServiceLocator.instance.notificationHandler.onNotificationTap.listen((data) {
      if (data.containsKey('alert_id')) {
        globalNavigatorKey.currentState?.pushNamed('/alerts');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system, // Support dark mode readiness
      navigatorKey: globalNavigatorKey,
      initialRoute: AppRouter.splashRoute,
      onGenerateRoute: AppRouter.generateRoute,
      debugShowCheckedModeBanner: false,
    );
  }
}
