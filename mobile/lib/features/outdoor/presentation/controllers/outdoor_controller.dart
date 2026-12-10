import 'package:flutter/foundation.dart';
import '../../data/models/outdoor_models.dart';
import '../../data/repositories/outdoor_repository.dart';

class OutdoorController extends ChangeNotifier {
  final OutdoorRepository _repository;

  List<ActivityProfileItem> _activities = List.of(kDefaultActivityProfiles);
  RainWindowData? _rainWindow;
  List<OutdoorReminderItem> _reminders = [];

  bool _isLoadingActivities = false;
  bool _isLoadingRainWindow = false;
  bool _isLoadingReminders = false;
  bool _isSavingReminder = false;
  String? _errorMessage;

  OutdoorController({required OutdoorRepository repository})
      : _repository = repository;

  List<ActivityProfileItem> get activities => List.unmodifiable(_activities);
  RainWindowData? get rainWindow => _rainWindow;
  List<OutdoorReminderItem> get reminders => List.unmodifiable(_reminders);

  bool get isLoadingActivities => _isLoadingActivities;
  bool get isLoadingRainWindow => _isLoadingRainWindow;
  bool get isLoadingReminders => _isLoadingReminders;
  bool get isSavingReminder => _isSavingReminder;
  String? get errorMessage => _errorMessage;

  Future<void> loadActivities() async {
    _isLoadingActivities = true;
    notifyListeners();
    try {
      _activities = await _repository.getActivities();
    } catch (e) {
      debugPrint('⚠️ OutdoorController.loadActivities failed: $e');
    } finally {
      _isLoadingActivities = false;
      notifyListeners();
    }
  }

  Future<void> loadRainWindow({
    required double lat,
    required double lng,
    String activity = 'run',
    int? durationMin,
  }) async {
    _isLoadingRainWindow = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _rainWindow = await _repository.getRainWindow(
        lat: lat,
        lng: lng,
        activity: activity,
        durationMin: durationMin,
      );
    } catch (e) {
      _errorMessage = 'Gagal memuat Jendela Hujan.';
      debugPrint('⚠️ OutdoorController.loadRainWindow failed: $e');
    } finally {
      _isLoadingRainWindow = false;
      notifyListeners();
    }
  }

  Future<void> loadReminders() async {
    _isLoadingReminders = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _reminders = await _repository.getReminders();
    } catch (e) {
      _errorMessage = 'Gagal memuat daftar pengingat.';
      debugPrint('⚠️ OutdoorController.loadReminders failed: $e');
    } finally {
      _isLoadingReminders = false;
      notifyListeners();
    }
  }

  Future<OutdoorReminderItem?> createReminder({
    required double lat,
    required double lng,
    required String activityType,
    required DateTime targetTime,
    int notifyBeforeMinutes = 30,
  }) async {
    _isSavingReminder = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _repository.createReminder(
        OutdoorReminderCreatePayload(
          lat: lat,
          lng: lng,
          activityType: activityType,
          targetTime: targetTime,
          notifyBeforeMinutes: notifyBeforeMinutes,
        ),
      );
      _reminders = [..._reminders, created]
        ..sort((a, b) => a.targetTime.compareTo(b.targetTime));
      return created;
    } catch (e) {
      _errorMessage = 'Gagal menyimpan pengingat aktivitas.';
      debugPrint('⚠️ OutdoorController.createReminder failed: $e');
      return null;
    } finally {
      _isSavingReminder = false;
      notifyListeners();
    }
  }

  Future<bool> cancelReminder(String reminderId) async {
    try {
      await _repository.cancelReminder(reminderId);
      _reminders = _reminders
          .map((r) => r.id == reminderId
              ? OutdoorReminderItem(
                  id: r.id,
                  latRounded: r.latRounded,
                  lngRounded: r.lngRounded,
                  activityType: r.activityType,
                  targetTime: r.targetTime,
                  notifyBeforeMinutes: r.notifyBeforeMinutes,
                  notifyAt: r.notifyAt,
                  status: 'cancelled',
                  lastRainRisk: r.lastRainRisk,
                  sentAt: r.sentAt,
                  createdAt: r.createdAt,
                )
              : r)
          .toList();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal membatalkan pengingat.';
      notifyListeners();
      return false;
    }
  }
}
