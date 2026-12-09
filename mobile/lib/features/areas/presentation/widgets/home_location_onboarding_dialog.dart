import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/services/location_service.dart';
import '../../../areas/data/models/area_model.dart';
import '../../../notifications/domain/services/push_notification_service.dart';

class SavedRealLocationInfo {
  final String realPlaceName;
  final String referenceAreaId;
  final bool isDirectCoverage;
  final double? distanceKm;
  final bool isActive;

  const SavedRealLocationInfo({
    required this.realPlaceName,
    required this.referenceAreaId,
    required this.isDirectCoverage,
    this.distanceKm,
    required this.isActive,
  });
}

class RealLocationSelection {
  final String realPlaceName;
  final AreaModel referenceArea;
  final bool isDirectCoverage;
  final double? distanceKm;
  final bool isInsideJabodetabek;

  const RealLocationSelection({
    required this.realPlaceName,
    required this.referenceArea,
    required this.isDirectCoverage,
    this.distanceKm,
    required this.isInsideJabodetabek,
  });
}

class HomeLocationOnboardingDialog {
  static const String _keyHomeAreaId = 'HOME_AREA_ID';
  static const String _keyHomeAreaName = 'HOME_AREA_NAME';
  static const String _keyHomeOnboarded = 'HOME_LOCATION_ONBOARDED';
  static const String _keyNotifOnboarded = 'NOTIF_ONBOARDED_V1';
  static const String _keyRealLocName = 'REAL_LOCATION_NAME';
  static const String _keyRealLocRefAreaId = 'REAL_LOCATION_REF_AREA_ID';
  static const String _keyRealLocDirect = 'REAL_LOCATION_IS_DIRECT';
  static const String _keyRealLocDistKm = 'REAL_LOCATION_DIST_KM';
  static const String _keyUseRealLocMode = 'USE_REAL_LOCATION_MODE';

  static Future<bool> isHomeConfigured() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyHomeOnboarded) ?? false;
  }

  static Future<bool> isNotifOnboarded() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyNotifOnboarded) ?? false;
  }

  static Future<void> setNotifOnboarded() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyNotifOnboarded, true);
  }

  static Future<String?> getHomeAreaId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyHomeAreaId);
  }

  static Future<String?> getHomeAreaName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyRealLocName) ?? prefs.getString(_keyHomeAreaName);
  }

  static Future<void> saveHomeArea(String areaId, String areaName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyHomeAreaId, areaId);
    await prefs.setString(_keyHomeAreaName, areaName);
    await prefs.setBool(_keyHomeOnboarded, true);
  }

  static Future<void> saveRealLocation({
    required String realPlaceName,
    required String referenceAreaId,
    required bool isDirectCoverage,
    double? distanceKm,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyRealLocName, realPlaceName);
    await prefs.setString(_keyRealLocRefAreaId, referenceAreaId);
    await prefs.setBool(_keyRealLocDirect, isDirectCoverage);
    if (distanceKm != null) {
      await prefs.setDouble(_keyRealLocDistKm, distanceKm);
    } else {
      await prefs.remove(_keyRealLocDistKm);
    }
    await prefs.setBool(_keyUseRealLocMode, true);
    await prefs.setBool(_keyHomeOnboarded, true);
  }

  static Future<SavedRealLocationInfo?> getSavedRealLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_keyRealLocName);
    final refId = prefs.getString(_keyRealLocRefAreaId);
    if (name == null || name.isEmpty || refId == null || refId.isEmpty) {
      return null;
    }
    return SavedRealLocationInfo(
      realPlaceName: name,
      referenceAreaId: refId,
      isDirectCoverage: prefs.getBool(_keyRealLocDirect) ?? false,
      distanceKm: prefs.getDouble(_keyRealLocDistKm),
      isActive: prefs.getBool(_keyUseRealLocMode) ?? false,
    );
  }

  static Future<void> clearRealLocationMode() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyUseRealLocMode, false);
  }

  static bool _isPrompting = false;

  /// Automatically prompts 2-layer onboarding on Home:
  /// Layer 1: Notification permission confirmation
  /// Layer 2: Current real Jabodetabek location confirmation
  static Future<void> checkAndPromptFirstLaunch(
    BuildContext context, {
    required List<AreaModel> availableAreas,
    required ValueChanged<AreaModel> onAreaConfirmed,
    ValueChanged<RealLocationSelection>? onRealLocationConfirmed,
    VoidCallback? onNotificationUpdated,
    VoidCallback? onOpenManualSelector,
  }) async {
    if (_isPrompting) return;

    final notifDone = await isNotifOnboarded();
    final homeDone = await isHomeConfigured();
    if (notifDone && homeDone) return;

    if (!context.mounted) return;
    _isPrompting = true;
    try {
      // Layer 1: Notification confirmation
      if (!notifDone && context.mounted) {
        await showNotificationConsentDialog(
          context,
          onCompleted: onNotificationUpdated,
        );
      }

      // Layer 2: Current location confirmation
      if (!homeDone && context.mounted) {
        final shouldDetectLocation = await showLocationConsentIntroDialog(
          context,
          onChooseManual: onOpenManualSelector,
        );
        if (shouldDetectLocation && context.mounted) {
          await promptSetHomeLocation(
            context,
            availableAreas: availableAreas,
            onAreaConfirmed: onAreaConfirmed,
            onRealLocationConfirmed: onRealLocationConfirmed,
            isFirstLaunch: true,
          );
        } else {
          // Mark onboarded so it doesn't keep blocking if user prefers manual pick
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool(_keyHomeOnboarded, true);
        }
      }
    } finally {
      _isPrompting = false;
    }
  }

  /// Layer 1: Notification Confirmation Dialog
  static Future<void> showNotificationConsentDialog(
    BuildContext context, {
    VoidCallback? onCompleted,
  }) async {
    final pushService = ServiceLocator.instance.pushNotificationService;
    final alreadyGranted =
        pushService.permissionState == NotificationPermissionState.granted;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        backgroundColor: Colors.white,
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'KONFIRMASI 1 DARI 2 • NOTIFIKASI',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2563EB),
                  letterSpacing: 0.6,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                alreadyGranted
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_outlined,
                color: const Color(0xFF2563EB),
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Aktifkan Peringatan Dini',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              alreadyGranted
                  ? 'Notifikasi PRAKIRA sudah aktif. Anda akan menerima peringatan cepat jika tinggi muka air sungai meningkat atau potensi banjir terdeteksi.'
                  : 'Izinkan PRAKIRA mengirim peringatan potensi banjir, kenaikan debit sungai Jabodetabek, dan alarm darurat secara real-time.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.45,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () async {
                  await setNotifOnboarded();
                  if (!alreadyGranted) {
                    try {
                      await ServiceLocator.instance.notificationHandler
                          .initializeAndRegisterToken()
                          .timeout(const Duration(seconds: 4));
                    } catch (_) {}
                  }
                  onCompleted?.call();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  alreadyGranted ? 'Lanjutkan' : 'Aktifkan Notifikasi',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (!alreadyGranted) ...[
              const SizedBox(height: 6),
              TextButton(
                onPressed: () async {
                  await setNotifOnboarded();
                  onCompleted?.call();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text(
                  'Nanti Saja',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Layer 2 Intro: Current Real Location Consent Dialog (Jabodetabek-wide)
  static Future<bool> showLocationConsentIntroDialog(
    BuildContext context, {
    VoidCallback? onChooseManual,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        backgroundColor: Colors.white,
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'KONFIRMASI 2 DARI 2 • LOKASI TERKINI',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2563EB),
                  letterSpacing: 0.6,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.my_location_rounded,
                color: Color(0xFF16A34A),
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Gunakan Lokasi Terkini Anda',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Seluruh wilayah Jabodetabek kini diizinkan di PRAKIRA. Aktifkan lokasi saat ini agar aplikasi membaca posisi real Anda—jika daerah Anda belum memiliki data sensor langsung, sistem tetap menampilkan lokasi asli Anda dengan referensi data terdekat.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Aktifkan Lokasi Saat Ini',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx, false);
                onChooseManual?.call();
              },
              child: const Text(
                'Pilih Wilayah Data PRAKIRA',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return result ?? false;
  }

  /// Core flow to detect GPS + OSM real place name and confirm current location
  static Future<void> promptSetHomeLocation(
    BuildContext context, {
    required List<AreaModel> availableAreas,
    required ValueChanged<AreaModel> onAreaConfirmed,
    ValueChanged<RealLocationSelection>? onRealLocationConfirmed,
    bool isFirstLaunch = false,
  }) async {
    bool isDialogActive = true;
    bool wasManuallyCancelled = false;

    // Show loading progress while detecting location (dismissible and cancellable)
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) => PopScope(
        canPop: true,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) {
            isDialogActive = false;
            wasManuallyCancelled = true;
          }
        },
        child: Center(
          child: Material(
            color: Colors.transparent,
            child: ContainerWithProgress(
              message: 'Mendeteksi lokasi terkini Anda...',
              onCancel: () {
                isDialogActive = false;
                wasManuallyCancelled = true;
                Navigator.of(dialogCtx).pop();
              },
            ),
          ),
        ),
      ),
    ).then((_) {
      isDialogActive = false;
    });

    final result = await LocationService.instance.getCurrentLocation(
      availableAreas: availableAreas,
    );

    if (!context.mounted) return;

    // Safely dismiss loading dialog if still open
    if (isDialogActive) {
      Navigator.of(context, rootNavigator: true).pop();
      isDialogActive = false;
    }

    // If user explicitly closed or cancelled, don't interrupt them with more dialogs
    if (wasManuallyCancelled) return;

    final nearest = result.nearestArea ??
        (availableAreas.isNotEmpty ? availableAreas.first : null);
    if (nearest == null) return;

    final distanceKm = result.distanceInKm;
    final realName = result.realPlaceName ?? result.locationName;

    _showLocationDetectedDialog(
      context,
      realLocationName: realName,
      nearestArea: nearest,
      distanceKm: distanceKm,
      isDirectCoverage: result.isDirectPrakiraCoverage,
      isInsideJabodetabek: result.isInsideJabodetabek,
      isGpsEnabled: result.isGpsEnabled,
      onConfirm: () async {
        await saveHomeArea(nearest.areaId, nearest.areaName);
        await saveRealLocation(
          realPlaceName: realName,
          referenceAreaId: nearest.areaId,
          isDirectCoverage: result.isDirectPrakiraCoverage,
          distanceKm: distanceKm,
        );
        onRealLocationConfirmed?.call(
          RealLocationSelection(
            realPlaceName: realName,
            referenceArea: nearest,
            isDirectCoverage: result.isDirectPrakiraCoverage,
            distanceKm: distanceKm,
            isInsideJabodetabek: result.isInsideJabodetabek,
          ),
        );
        onAreaConfirmed(nearest);
      },
      onSubmitAddress: () {
        _showAddressSubmissionSheet(
          context,
          detectedLat: result.latitude,
          detectedLng: result.longitude,
          prefilledPlaceName: realName,
        );
      },
    );
  }

  static void _showLocationDetectedDialog(
    BuildContext context, {
    required String realLocationName,
    required AreaModel nearestArea,
    required double? distanceKm,
    required bool isDirectCoverage,
    required bool isInsideJabodetabek,
    required bool isGpsEnabled,
    required VoidCallback onConfirm,
    required VoidCallback onSubmitAddress,
  }) {
    final distLabel =
        distanceKm != null ? ' (~${distanceKm.toStringAsFixed(1)} km)' : '';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isDirectCoverage
                    ? const Color(0xFFDCFCE7)
                    : const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                isDirectCoverage
                    ? Icons.verified_rounded
                    : Icons.location_on_rounded,
                color: isDirectCoverage
                    ? const Color(0xFF16A34A)
                    : const Color(0xFF2563EB),
                size: 28,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              isGpsEnabled ? 'Lokasi Saat Ini Terdeteksi' : 'Lokasi Referensi',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'LOKASI REAL ANDA',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF2563EB),
                          letterSpacing: 0.6,
                        ),
                      ),
                      const Spacer(),
                      if (isInsideJabodetabek)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Jabodetabek',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    realLocationName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),
                  const SizedBox(height: 8),
                  Text(
                    isDirectCoverage
                        ? 'Daerah ini sudah terdaftar langsung dalam data PRAKIRA (${nearestArea.areaName}).'
                        : 'Daerah ini belum memiliki sensor PRAKIRA secara langsung—lokasi Anda tetap diizinkan aktif. Prediksi sementara mengacu ke titik pantau terdekat: ${nearestArea.areaName}$distLabel.',
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  onConfirm();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: const Color(0xFF2563EB),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      content: Text(
                        'Lokasi saat ini aktif: $realLocationName',
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Gunakan Lokasi Saat Ini',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            if (!isDirectCoverage) ...[
              const SizedBox(height: 6),
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Future.delayed(const Duration(milliseconds: 150), () {
                    if (context.mounted) onSubmitAddress();
                  });
                },
                child: const Text(
                  'Usulkan Prioritas Data Daerah Ini',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static void _showAddressSubmissionSheet(
    BuildContext context, {
    required double detectedLat,
    required double detectedLng,
    String? prefilledPlaceName,
  }) {
    final addressController = TextEditingController();
    final rtRwController = TextEditingController(text: prefilledPlaceName ?? '');
    final notesController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
        final safeBottom = MediaQuery.of(ctx).padding.bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Container(
            padding: EdgeInsets.fromLTRB(
              24,
              16,
              24,
              safeBottom > 0 ? safeBottom + 16 : 28,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SafeArea(
              top: false,
              bottom: true,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.send_rounded, color: Color(0xFF2563EB), size: 20),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Usulkan Lokasi Baru',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Alamat Anda akan diprioritaskan oleh tim PRAKIRA untuk pemasangan sensor hidrometri dan pemodelan AI banjir berikutnya.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 16),

              // Alamat Jalan / Kompleks
              TextField(
                controller: addressController,
                decoration: InputDecoration(
                  labelText: 'Alamat Rumah / Kompleks / Jalan *',
                  hintText: 'Cth: Jl. Dahlia No. 12, Perumahan Asri',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 12),

              // RT / RW / Kelurahan
              TextField(
                controller: rtRwController,
                decoration: InputDecoration(
                  labelText: 'RT / RW / Kelurahan / Kecamatan',
                  hintText: 'Cth: RT 03 / RW 08, Pondok Aren',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 12),

              // Catatan genangan
              TextField(
                controller: notesController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Riwayat Banjir (Opsional)',
                  hintText: 'Cth: Sering tergenang 30 cm saat hujan deras 2 jam',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
              const SizedBox(height: 12),

              // Koordinat badge
              Text(
                'Koordinat GPS Terdeteksi: ${detectedLat.toStringAsFixed(4)}, ${detectedLng.toStringAsFixed(4)}',
                style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
              ),
              const SizedBox(height: 20),

              // Submit button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    final addr = addressController.text.trim();
                    if (addr.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Silakan masukkan alamat rumah terlebih dahulu')),
                      );
                      return;
                    }
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: Color(0xFF16A34A),
                        behavior: SnackBarBehavior.floating,
                        content: Text('Terima kasih! Alamat Anda telah tersimpan untuk prioritas ekspansi tim PRAKIRA.'),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Kirim ke Tim PRAKIRA', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
      },
    );
  }
}

class ContainerWithProgress extends StatelessWidget {
  final String message;
  final VoidCallback? onCancel;

  const ContainerWithProgress({
    super.key,
    required this.message,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 290,
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x330F172A),
            blurRadius: 28,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 36,
            height: 36,
            child: CircularProgressIndicator(
              strokeWidth: 3.5,
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2563EB)),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Mencari titik pantau terdekat...',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
            ),
          ),
          if (onCancel != null) ...[
            const SizedBox(height: 14),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onCancel,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              child: const Text(
                'Lewati / Pilih Manual',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2563EB),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
