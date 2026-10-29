import 'package:flutter/material.dart';
import '../../../../app/router.dart';
import '../../../../core/di/service_locator.dart';
import '../controllers/auth_controller.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/app_button.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final AuthController _authController = ServiceLocator.instance.authController;
  final TextEditingController _emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _authController.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    _authController.removeListener(_onAuthChanged);
    _emailController.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    if (!mounted) return;
    final status = _authController.status;

    if (status == AuthStatus.unauthenticated && _authController.error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Instruksi reset telah dikirim jika email terdaftar'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
      Navigator.pushReplacementNamed(
        context,
        AppRouter.resetPasswordRoute,
        arguments: _emailController.text.trim(),
      );
    } else if (status == AuthStatus.authenticationFailure) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_authController.error?.message ?? 'Gagal'),
          backgroundColor: AppColors.red500,
        ),
      );
    }
    setState(() {});
  }

  Future<void> _handleSend() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan email yang valid'),
          backgroundColor: AppColors.yellow700,
        ),
      );
      return;
    }
    await _authController.forgotPassword(email);
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = _authController.status == AuthStatus.authenticating;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.lock_reset_rounded,
                  size: 32,
                  color: Color(0xFFDC2626),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Lupa Password',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Masukkan email Anda. Kami akan mengirim kode untuk mereset password.',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),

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
              const SizedBox(height: 24),

              AppButton(
                label: isLoading ? 'Mengirim...' : 'Kirim Kode Reset',
                onPressed: isLoading ? () {} : _handleSend,
                type: AppButtonType.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
