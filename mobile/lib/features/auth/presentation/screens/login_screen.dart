import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../../app/router.dart';
import '../../../../app/config/app_config.dart';
import '../../../../core/di/service_locator.dart';
import '../controllers/auth_controller.dart';
import '../../../../app/theme/app_colors.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final AuthController _authController = ServiceLocator.instance.authController;
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isPrimaryPressed = false;
  bool _isGooglePressed = false;

  late final AnimationController _ambientController;
  late final AnimationController _entranceController;
  late final Animation<double> _cardFade;
  late final Animation<Offset> _cardSlide;

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: '219115849710-7fmup2ejki38r8mehii05s4ntpp5nb8v.apps.googleusercontent.com',
    scopes: ['email'],
  );

  @override
  void initState() {
    super.initState();
    _authController.addListener(_onAuthChanged);

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _cardFade = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );
    _cardSlide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutCubic,
      ),
    );

    _entranceController.forward();
  }

  @override
  void dispose() {
    _authController.removeListener(_onAuthChanged);
    _ambientController.dispose();
    _entranceController.dispose();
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

  InputDecoration _iosInputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFF94A3B8),
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: Icon(icon, color: const Color(0xFF64748B), size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF3F6FB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE6ECF5), width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = _authController.status == AuthStatus.authenticating;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      body: Stack(
        children: [
          // Soft ambient sky gradient backdrop
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFE8F1FF),
                  Color(0xFFF5F8FF),
                  Color(0xFFFFFFFF),
                ],
              ),
            ),
          ),

          // Dynamic floating ambient orbs (iOS atmospheric depth)
          AnimatedBuilder(
            animation: _ambientController,
            builder: (context, _) {
              final t = _ambientController.value;
              return Stack(
                children: [
                  Positioned(
                    top: -70 + (t * 24),
                    right: -50 + (t * 14),
                    child: Container(
                      width: 240,
                      height: 240,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFF3B82F6).withValues(alpha: 0.20),
                            const Color(0xFF3B82F6).withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -60 - (t * 20),
                    left: -70 + (t * 18),
                    child: Container(
                      width: 260,
                      height: 260,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFF0EA5E9).withValues(alpha: 0.16),
                            const Color(0xFF0EA5E9).withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 24.0),
                child: FadeTransition(
                  opacity: _cardFade,
                  child: SlideTransition(
                    position: _cardSlide,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Brand header
                        Center(
                          child: Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF2563EB).withValues(alpha: 0.22),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: Image.asset(
                                'assets/images/prakira_logo.png',
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
                                    ),
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: const Icon(
                                    Icons.water_drop_rounded,
                                    size: 38,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Selamat Datang di PRAKIRA',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Sistem Prediksi & Peringatan Dini Banjir',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF64748B),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 28),

                        // Frosted iOS-style form surface
                        ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.88),
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.95),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF0F172A).withValues(alpha: 0.06),
                                    blurRadius: 30,
                                    offset: const Offset(0, 14),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Text(
                                    'Email',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF334155),
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  TextField(
                                    controller: _emailController,
                                    enabled: !isLoading,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0F172A),
                                    ),
                                    decoration: _iosInputDecoration(
                                      hint: 'nama@email.com',
                                      icon: Icons.mail_outline_rounded,
                                    ),
                                  ),
                                  const SizedBox(height: 16),

                                  const Text(
                                    'Kata Sandi',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF334155),
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  TextField(
                                    controller: _passwordController,
                                    obscureText: _obscurePassword,
                                    enabled: !isLoading,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) => isLoading ? null : _handleLogin(),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0F172A),
                                    ),
                                    decoration: _iosInputDecoration(
                                      hint: 'Masukkan kata sandi',
                                      icon: Icons.lock_outline_rounded,
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_off_outlined
                                              : Icons.visibility_outlined,
                                          size: 20,
                                          color: const Color(0xFF64748B),
                                        ),
                                        onPressed: () => setState(
                                          () => _obscurePassword = !_obscurePassword,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: GestureDetector(
                                      onTap: () => Navigator.pushNamed(
                                        context,
                                        AppRouter.forgotPasswordRoute,
                                      ),
                                      child: const Padding(
                                        padding: EdgeInsets.symmetric(vertical: 4),
                                        child: Text(
                                          'Lupa kata sandi?',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF2563EB),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 18),

                                  // Dynamic interactive primary button
                                  GestureDetector(
                                    onTapDown: isLoading
                                        ? null
                                        : (_) => setState(() => _isPrimaryPressed = true),
                                    onTapUp: isLoading
                                        ? null
                                        : (_) => setState(() => _isPrimaryPressed = false),
                                    onTapCancel: () =>
                                        setState(() => _isPrimaryPressed = false),
                                    onTap: isLoading ? null : _handleLogin,
                                    child: AnimatedScale(
                                      scale: _isPrimaryPressed ? 0.97 : 1.0,
                                      duration: const Duration(milliseconds: 110),
                                      curve: Curves.easeOut,
                                      child: Container(
                                        height: 52,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: isLoading
                                                ? [
                                                    const Color(0xFF93C5FD),
                                                    const Color(0xFF60A5FA),
                                                  ]
                                                : [
                                                    const Color(0xFF3B82F6),
                                                    const Color(0xFF2563EB),
                                                  ],
                                          ),
                                          borderRadius: BorderRadius.circular(16),
                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(0xFF2563EB)
                                                  .withValues(alpha: 0.28),
                                              blurRadius: 16,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: Center(
                                          child: isLoading
                                              ? const Row(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    CupertinoActivityIndicator(
                                                      color: Colors.white,
                                                    ),
                                                    SizedBox(width: 10),
                                                    Text(
                                                      'Memverifikasi...',
                                                      style: TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 15,
                                                        fontWeight: FontWeight.w700,
                                                      ),
                                                    ),
                                                  ],
                                                )
                                              : const Text(
                                                  'Masuk',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 15.5,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: 0.2,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 18),

                                  Row(
                                    children: [
                                      const Expanded(
                                        child: Divider(color: Color(0xFFE2E8F0)),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14),
                                        child: Text(
                                          'atau',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.grey[500],
                                          ),
                                        ),
                                      ),
                                      const Expanded(
                                        child: Divider(color: Color(0xFFE2E8F0)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),

                                  // Elegant Apple-HIG inspired Google Sign-In button
                                  GestureDetector(
                                    onTapDown: isLoading
                                        ? null
                                        : (_) => setState(() => _isGooglePressed = true),
                                    onTapUp: isLoading
                                        ? null
                                        : (_) => setState(() => _isGooglePressed = false),
                                    onTapCancel: () =>
                                        setState(() => _isGooglePressed = false),
                                    onTap: isLoading ? null : _handleSsoGoogle,
                                    child: AnimatedScale(
                                      scale: _isGooglePressed ? 0.97 : 1.0,
                                      duration: const Duration(milliseconds: 110),
                                      curve: Curves.easeOut,
                                      child: Container(
                                        height: 50,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF8FAFC),
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(
                                            color: const Color(0xFFE2E8F0),
                                            width: 1.2,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Container(
                                              width: 24,
                                              height: 24,
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: const Color(0xFFE2E8F0),
                                                ),
                                              ),
                                              child: const Center(
                                                child: Text(
                                                  'G',
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w900,
                                                    color: Color(0xFFEA4335),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            const Text(
                                              'Lanjutkan dengan Google',
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF0F172A),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Belum punya akun? ',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRouter.registerRoute,
                              ),
                              child: const Text(
                                'Daftar Sekarang',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2563EB),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
