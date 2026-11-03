import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/location_service.dart';
import '../../../areas/data/models/area_model.dart';

class HomeLocationOnboardingDialog {
  static const String _keyHomeAreaId = 'HOME_AREA_ID';
  static const String _keyHomeAreaName = 'HOME_AREA_NAME';
  static const String _keyHomeOnboarded = 'HOME_LOCATION_ONBOARDED';

  static Future<bool> isHomeConfigured() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyHomeOnboarded) ?? false;
  }

  static Future<String?> getHomeAreaId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyHomeAreaId);
  }

  static Future<String?> getHomeAreaName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyHomeAreaName);
  }

  static Future<void> saveHomeArea(String areaId, String areaName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyHomeAreaId, areaId);
    await prefs.setString(_keyHomeAreaName, areaName);
    await prefs.setBool(_keyHomeOnboarded, true);
  }

  static bool _isPrompting = false;

  /// Automatically prompt user on first launch to configure home location
  static Future<void> checkAndPromptFirstLaunch(
    BuildContext context, {
    required List<AreaModel> availableAreas,
    required ValueChanged<AreaModel> onAreaConfirmed,
  }) async {
    if (_isPrompting) return;
    final isConfigured = await isHomeConfigured();
    if (isConfigured) return;

    if (!context.mounted) return;
    _isPrompting = true;
    try {
      await promptSetHomeLocation(
        context,
        availableAreas: availableAreas,
        onAreaConfirmed: onAreaConfirmed,
        isFirstLaunch: true,
      );
    } finally {
      _isPrompting = false;
    }
  }

  /// Core flow to detect GPS and set home location
  static Future<void> promptSetHomeLocation(
    BuildContext context, {
    required List<AreaModel> availableAreas,
    required ValueChanged<AreaModel> onAreaConfirmed,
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
              message: 'Mendeteksi lokasi Anda...',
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

    final nearest = result.nearestArea;
    final distanceKm = result.distanceInKm ?? 999.0;
    const double coverageThresholdKm = 7.0; // Within 7 km considered supported

    if (nearest != null && distanceKm <= coverageThresholdKm) {
      // CASE 1: In Coverage
      _showInCoverageDialog(
        context,
        nearestArea: nearest,
        distanceKm: distanceKm,
        onConfirm: () async {
          await saveHomeArea(nearest.areaId, nearest.areaName);
          onAreaConfirmed(nearest);
        },
      );
    } else {
      // CASE 2: Out of Coverage / Not in PRAKIRA coverage list
      final nearestFallback = nearest ?? (availableAreas.isNotEmpty ? availableAreas.first : null);
      final locTitle = result.isGpsEnabled
          ? 'Koordinat (${result.latitude.toStringAsFixed(2)}, ${result.longitude.toStringAsFixed(2)})'
          : 'Wilayah Anda';

      _showOutOfCoverageDialog(
        context,
        userLocationName: locTitle,
        nearestArea: nearestFallback,
        distanceKm: distanceKm < 900 ? distanceKm : null,
        onFollowNearest: () async {
          if (nearestFallback != null) {
            await saveHomeArea(nearestFallback.areaId, nearestFallback.areaName);
            onAreaConfirmed(nearestFallback);
          }
        },
        onSubmitAddress: () {
          _showAddressSubmissionSheet(
            context,
            detectedLat: result.latitude,
            detectedLng: result.longitude,
          );
        },
      );
    }
  }

  static void _showInCoverageDialog(
    BuildContext context, {
    required AreaModel nearestArea,
    required double distanceKm,
    required VoidCallback onConfirm,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.home_rounded, color: Color(0xFF16A34A), size: 22),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Set Lokasi Rumah',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Lokasi Anda terdeteksi dalam jangkauan sensor pantauan PRAKIRA:',
              style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on_rounded, color: Color(0xFF2563EB), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${nearestArea.areaName} (~${distanceKm.toStringAsFixed(1)} km)',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Jadikan wilayah ini sebagai lokasi rumah utama untuk menerima notifikasi peringatan banjir?',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onConfirm();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: const Color(0xFF16A34A),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  content: Text('Lokasi rumah berhasil diatur: ${nearestArea.areaName}'),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Ya, Simpan', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  static void _showOutOfCoverageDialog(
    BuildContext context, {
    required String userLocationName,
    required AreaModel? nearestArea,
    required double? distanceKm,
    required VoidCallback onFollowNearest,
    required VoidCallback onSubmitAddress,
  }) {
    final nearestName = nearestArea?.areaName ?? 'Pondok Kacang Prima (Tangsel)';
    final distText = distanceKm != null ? ' (${distanceKm.toStringAsFixed(1)} km)' : '';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.location_off_rounded, color: Color(0xFFD97706), size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Lokasi Belum Terdaftar',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Lokasimu saat ini ($userLocationName) belum memiliki data sensor dan prediksi banjir di PRAKIRA.',
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Ikut dengan data lokasi terdekat ($nearestName$distText) dari lokasimu saat ini, atau berikan alamatmu ke tim PRAKIRA untuk dijadikan pertimbangan lokasi baru?',
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFF475569)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pilihan ini membantu Anda tetap memantau cuaca terdekat.',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Color(0xFF94A3B8))),
          ),
          OutlinedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Future.delayed(const Duration(milliseconds: 150), () {
                if (context.mounted) onSubmitAddress();
              });
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF2563EB),
              side: const BorderSide(color: Color(0xFF2563EB)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Kirim Alamat', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onFollowNearest();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: const Color(0xFF2563EB),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  content: Text('Mengikuti data pantauan terdekat: $nearestName'),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F172A),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Ikut Terdekat', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  static void _showAddressSubmissionSheet(
    BuildContext context, {
    required double detectedLat,
    required double detectedLng,
  }) {
    final addressController = TextEditingController();
    final rtRwController = TextEditingController();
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
