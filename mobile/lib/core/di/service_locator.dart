import 'package:flutter/foundation.dart';

import '../storage/secure_token_storage.dart';
import '../storage/session_manager.dart';
import '../network/api_client.dart';

import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';

import '../../features/areas/data/storage/area_selection_storage.dart';
import '../../features/areas/data/datasources/area_remote_datasource.dart';
import '../../features/areas/data/repositories/area_repository.dart';
import '../../features/areas/presentation/controllers/area_controller.dart';

import '../../features/predictions/data/datasources/prediction_remote_datasource.dart';
import '../../features/predictions/data/repositories/prediction_repository.dart';

import '../../features/alerts/data/datasources/alert_remote_datasource.dart';
import '../../features/alerts/data/repositories/alert_repository.dart';

import '../../features/dashboard/presentation/controllers/dashboard_controller.dart';
import '../../features/areas/presentation/controllers/area_detail_controller.dart';
import '../../features/map/presentation/controllers/flood_map_controller.dart';

import '../../features/notifications/domain/services/push_notification_service.dart';
import '../../features/notifications/data/services/firebase_push_notification_service.dart';
import '../../features/notifications/data/datasources/notification_remote_datasource.dart';
import '../../features/notifications/data/datasources/device_registration_remote_datasource.dart';
import '../../features/notifications/data/repositories/notification_repository.dart';
import '../../features/notifications/presentation/controllers/notification_handler.dart';
import '../services/feature_flag_service.dart';
import '../../features/reports/data/datasources/report_remote_datasource.dart';
import '../../features/reports/data/repositories/report_repository.dart';
import '../../features/reports/data/storage/report_offline_queue.dart';
import '../../features/reports/presentation/controllers/report_controller.dart';
import '../../features/outdoor/data/datasources/outdoor_remote_datasource.dart';
import '../../features/outdoor/data/repositories/outdoor_repository.dart';
import '../../features/outdoor/presentation/controllers/outdoor_controller.dart';

class ServiceLocator {
  static final ServiceLocator _instance = ServiceLocator._internal();

  static ServiceLocator get instance => _instance;

  ServiceLocator._internal();

  late final SecureTokenStorage secureTokenStorage;
  late final SessionManager sessionManager;
  late final ApiClient apiClient;

  late final AuthRemoteDataSource authRemoteDataSource;
  late final AuthRepository authRepository;
  late final AuthController authController;

  late final AreaSelectionStorage areaSelectionStorage;
  late final AreaRemoteDataSource areaRemoteDataSource;
  late final AreaRepository areaRepository;
  late final AreaController areaController;

  late final PredictionRemoteDataSource predictionRemoteDataSource;
  late final PredictionRepository predictionRepository;

  late final AlertRemoteDataSource alertRemoteDataSource;
  late final AlertRepository alertRepository;

  late final DashboardController dashboardController;
  late final AreaDetailController areaDetailController;
  late final FloodMapController floodMapController;

  late final PushNotificationService pushNotificationService;
  late final NotificationRemoteDataSource notificationRemoteDataSource;
  late final DeviceRegistrationRemoteDataSource deviceRegistrationRemoteDataSource;
  late final NotificationRepository notificationRepository;
  late final NotificationHandler notificationHandler;

  late final FeatureFlagService featureFlagService;
  late final ReportRemoteDataSource reportRemoteDataSource;
  late final ReportRepository reportRepository;
  late final ReportOfflineQueue reportOfflineQueue;
  late final ReportController reportController;

  late final OutdoorRemoteDataSource outdoorRemoteDataSource;
  late final OutdoorRepository outdoorRepository;
  late final OutdoorController outdoorController;

  Future<void> init() async {
    debugPrint('🔵 DI 1: Starting ServiceLocator');

    // ==========================================
    // 1. STORAGE
    // ==========================================

    secureTokenStorage = FlutterSecureTokenStorageImpl();

    debugPrint('🔵 DI 2: SecureTokenStorage created');

    sessionManager = SessionManager(
      storage: secureTokenStorage,
    );

    debugPrint('🔵 DI 3: SessionManager created');

    await sessionManager.initialize();

    debugPrint('✅ DI 4: SessionManager initialized');

    // ==========================================
    // 2. NETWORK
    // ==========================================

    apiClient = DioApiClient(
      sessionManager: sessionManager,
    );

    featureFlagService = FeatureFlagService(
      apiClient: apiClient,
    );

    debugPrint('✅ DI 5: ApiClient created');

    // ==========================================
    // 3. DATA SOURCES
    // ==========================================

    authRemoteDataSource = AuthRemoteDataSourceImpl(
      apiClient: apiClient,
    );

    areaRemoteDataSource = AreaRemoteDataSourceImpl(
      apiClient: apiClient,
    );

    predictionRemoteDataSource = PredictionRemoteDataSourceImpl(
      apiClient: apiClient,
    );

    alertRemoteDataSource = AlertRemoteDataSourceImpl(
      apiClient: apiClient,
    );

    notificationRemoteDataSource = NotificationRemoteDataSourceImpl(
      apiClient: apiClient,
    );
    
    deviceRegistrationRemoteDataSource = DeviceRegistrationRemoteDataSourceImpl(
      apiClient: apiClient,
    );

    reportRemoteDataSource = ReportRemoteDataSourceImpl(
      apiClient: apiClient,
    );

    outdoorRemoteDataSource = OutdoorRemoteDataSourceImpl(
      apiClient: apiClient,
    );

    debugPrint('✅ DI 6: DataSources created');

    // ==========================================
    // 4. REPOSITORIES
    // ==========================================

    authRepository = AuthRepositoryImpl(
      remoteDataSource: authRemoteDataSource,
      sessionManager: sessionManager,
    );

    debugPrint('🔵 DI 7: AuthRepository created');

    areaSelectionStorage = SharedPrefsAreaSelectionStorageImpl();

    debugPrint('🔵 DI 8: AreaSelectionStorage created');

    areaRepository = AreaRepositoryImpl(
      remoteDataSource: areaRemoteDataSource,
      selectionStorage: areaSelectionStorage,
    );

    predictionRepository = PredictionRepositoryImpl(
      remoteDataSource: predictionRemoteDataSource,
    );

    alertRepository = AlertRepositoryImpl(
      remoteDataSource: alertRemoteDataSource,
    );

    notificationRepository = NotificationRepository(
      remoteDataSource: notificationRemoteDataSource,
    );

    reportRepository = ReportRepositoryImpl(
      remoteDataSource: reportRemoteDataSource,
    );

    outdoorRepository = OutdoorRepositoryImpl(
      remoteDataSource: outdoorRemoteDataSource,
    );

    reportOfflineQueue = ReportOfflineQueue();

    debugPrint('✅ DI 9: Repositories created');

    // ==========================================
    // 5. PUSH NOTIFICATION
    // ==========================================

    pushNotificationService = FirebasePushNotificationService();

    debugPrint(
      '🔵 DI 10: Starting PushNotificationService',
    );

    try {
      await pushNotificationService.initialize().timeout(
        const Duration(seconds: 3),
        onTimeout: () {
          debugPrint('⚠️ DI 10: PushNotificationService timed out, continuing gracefully');
        },
      );
    } catch (e) {
      debugPrint('⚠️ DI 10: PushNotificationService init failed ($e), continuing gracefully');
    }

    notificationHandler = NotificationHandler(
      pushService: pushNotificationService,
      deviceRepo: deviceRegistrationRemoteDataSource,
    );

    debugPrint(
      '✅ DI 11: PushNotificationService & NotificationHandler initialized',
    );

    // ==========================================
    // 6. CONTROLLERS
    // ==========================================

    authController = AuthController(
      repository: authRepository,
      sessionManager: sessionManager,
      notificationHandler: notificationHandler,
    );

    debugPrint('✅ DI 12: AuthController created');

    areaController = AreaController(
      repository: areaRepository,
    );

    debugPrint('✅ DI 13: AreaController created');

    dashboardController = DashboardController(
      areaRepository: areaRepository,
    );

    areaDetailController = AreaDetailController(
      predictionRepository: predictionRepository,
      alertRepository: alertRepository,
    );

    floodMapController = FloodMapController(
      dashboardController: dashboardController,
    );

    reportController = ReportController(
      repository: reportRepository,
      offlineQueue: reportOfflineQueue,
    );

    outdoorController = OutdoorController(
      repository: outdoorRepository,
    );

    debugPrint(
        '🎉 DI 14: DashboardController, AreaDetailController & FloodMapController created');

    debugPrint(
      '🎉 DI COMPLETED SUCCESSFULLY',
    );
  }
}
