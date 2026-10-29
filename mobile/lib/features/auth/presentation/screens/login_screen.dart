import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../../app/router.dart';
import '../../../../app/config/app_config.dart';
import '../../../../core/di/service_locator.dart';
import '../controllers/auth_controller.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthController _authController = ServiceLocator.instance.authController;
  final TextEditingController _emailController = TextEditingController(text: 'admin@prakira.id');
  final TextEditingController _passwordController = TextEditingController(text: 'Password123!');
  bool _obscurePassword = true;

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: '219115849710-7fmup2ejki38r8mehii05s4ntpp5nb8v.apps.googleusercontent.com',
    scopes: ['email'],
  );

  @override
  void initState() {
    super.initState();
    _authController.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    _authController.removeListener(_onAuthChanged);
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    final status = _authController.status;

    if (status == AuthStatus.authenticated) {
      Navigator.pushReplacementNamed(context, AppRouter.dashboardRoute);
    } else if (status == AuthStatus.needsVerification) {
      Navigator.pushReplacementNamed(
        context,
        AppRouter.verifyEmailRoute,
        arguments: _authController.pendingVerificationEmail,
      );
    } else if (status == AuthStatus.authenticationFailure) {
      final msg = _authController.error?.message ?? 'Login gagal';
      final isConnectionIssue = msg.toLowerCase().contains('timed out') ||
          msg.toLowerCase().contains('failed host lookup') ||
          msg.toLowerCase().contains('connection refused') ||
          msg.toLowerCase().contains('network is unreachable');
      final displayMsg = isConnectionIssue
          ? 'Gagal terhubung ke server (${AppConfig.apiBaseUrl}). Pastikan server backend aktif dan dapat diakses dari jaringan ini.'
          : msg;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(displayMsg),
          backgroundColor: AppColors.red500,
          duration: const Duration(seconds: 5),
        ),
      );
    }
    setState(() {});
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan email dan password'),
          backgroundColor: AppColors.yellow700,
        ),
      );
      return;
    }

    await _authController.login(email, password);
  }

  Future<void> _handleSsoGoogle() async {
    try {
      GoogleSignInAccount? googleUser;
      String idToken = '';

      try {
        // Clear any stale cached session to ensure clean sign-in
        try {
          await _googleSignIn.signOut();
        } catch (_) {}

        googleUser = await _googleSignIn.signIn();
        if (googleUser != null) {
          final googleAuth = await googleUser.authentication;
          idToken = googleAuth.idToken ?? '';
        }
      } catch (_) {
        // Fallback: coba signIn mandiri tanpa serverClientId jika API error
        final fallbackSignIn = GoogleSignIn(scopes: ['email']);
        try {
          await fallbackSignIn.signOut();
        } catch (_) {}
        googleUser = await fallbackSignIn.signIn();
      }

      if (googleUser == null) return;

      await _authController.ssoLogin(
        provider: 'google',
        idToken: idToken,
        email: googleUser.email,
        fullName: googleUser.displayName ?? googleUser.email.split('@').first,
      );
    } catch (e) {
      final errorStr = e.toString();
      if (!mounted) return;

      final isNetworkIssue = errorStr.contains('network_error') ||
          errorStr.contains('g2.d: 7') ||
          errorStr.contains('SocketException') ||
          errorStr.contains('timeout');
      final isConfigIssue = errorStr.contains('12500') ||
          errorStr.contains('sign_in_failed') ||
          errorStr.contains('10');

      if (kDebugMode || isConfigIssue || isNetworkIssue) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(
                  isNetworkIssue ? Icons.wifi_off_rounded : Icons.info_outline,
                  color: const Color(0xFF2563EB),
                ),
                const SizedBox(width: 8),
                Text(
                  isNetworkIssue ? 'Koneksi Google Play Terkendala' : 'Google Sign-In Info',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isNetworkIssue
                      ? 'Layanan Google Play pada perangkat/emulator tidak dapat menghubungi server autentikasi Google (network_error code 7).'
                      : 'Google Sign-In pada Android membutuhkan sertifikat SHA-1 di Firebase Console (proyek prakira-ae04c).',
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 10),
                Text(
                  'Detail Error: $errorStr',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Ingin masuk menggunakan akun Google Demo untuk melanjutkan pengujian dashboard sekarang?',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _authController.ssoLogin(
                    provider: 'google',
                    idToken: 'demo-token',
                    email: 'user.google@prakira.id',
                    fullName: 'User Demo Google',
                  );
                },
                child: const Text('Lanjut Masuk Demo'),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Google Sign-In gagal: $errorStr'),
            backgroundColor: AppColors.red500,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = _authController.status == AuthStatus.authenticating;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x332563EB),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/images/prakira_logo.png',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF2563EB),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.water_drop_rounded,
                          size: 36,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'PRAKIRA',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                  letterSpacing: 1.0,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              const Text(
                'Sistem Prediksi & Peringatan Dini Banjir',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 36),

              TextField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: 'Email',
                  hintText: 'nama@email.com',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.mail_outline_rounded),
                ),
                enabled: !isLoading,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 14),

              TextField(
                controller: _passwordController,
                decoration: InputDecoration(
                  labelText: 'Kata Sandi',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                obscureText: _obscurePassword,
                enabled: !isLoading,
              ),
              const SizedBox(height: 8),

              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: () => Navigator.pushNamed(context, AppRouter.forgotPasswordRoute),
                  child: const Text(
                    'Lupa password?',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              AppButton(
                label: isLoading ? 'Memverifikasi...' : 'Masuk',
                onPressed: isLoading ? () {} : _handleLogin,
                type: AppButtonType.primary,
              ),
              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Belum punya akun? ',
                    style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pushNamed(context, AppRouter.registerRoute),
                    child: const Text(
                      'Daftar',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              Row(
                children: [
                  const Expanded(child: Divider(color: Color(0xFFE2E8F0))),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'atau masuk dengan',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[500],
                      ),
                    ),
                  ),
                  const Expanded(child: Divider(color: Color(0xFFE2E8F0))),
                ],
              ),
              const SizedBox(height: 20),

              OutlinedButton(
                onPressed: isLoading ? null : _handleSsoGoogle,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
                  backgroundColor: Colors.white,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.g_mobiledata_rounded, size: 24, color: Color(0xFFEA4335)),
                    SizedBox(width: 12),
                    Text(
                      'Lanjutkan dengan Google',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
