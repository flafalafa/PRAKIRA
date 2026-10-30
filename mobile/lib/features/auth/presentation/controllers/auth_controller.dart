import 'package:flutter/foundation.dart';
import '../../../../core/errors/failure.dart';
import '../../data/models/login_request.dart';
import '../../data/models/register_request.dart';
import '../../data/models/verify_email_request.dart';
import '../../data/models/sso_request.dart';
import '../../data/models/password_reset_request.dart';
import '../../data/repositories/auth_repository.dart';
import '../../../../core/storage/session_manager.dart';
import '../../../notifications/presentation/controllers/notification_handler.dart';

enum AuthStatus {
  unauthenticated,
  authenticating,
  authenticated,
  loggingOut,
  authenticationFailure,
  sessionExpired,
  needsVerification,
  registered,
}

class AuthController extends ChangeNotifier {
  final AuthRepository _repository;
  final SessionManager _sessionManager;
  final NotificationHandler? _notificationHandler;

  AuthStatus _status = AuthStatus.unauthenticated;
  AppFailure? _error;
  String? _pendingVerificationEmail;

  AuthController({
    required AuthRepository repository,
    required SessionManager sessionManager,
    NotificationHandler? notificationHandler,
  })  : _repository = repository,
        _sessionManager = sessionManager,
        _notificationHandler = notificationHandler;

  AuthStatus get status => _status;
  AppFailure? get error => _error;
  String get userName => _sessionManager.userName;
  String get userEmail => _sessionManager.userEmail;
  String? get authProvider => _sessionManager.authProvider;
  String? get pendingVerificationEmail => _pendingVerificationEmail;

  Future<void> restoreSession() async {
    await _sessionManager.initialize();
    final hasValidSession = await _sessionManager.hasValidSession();

    if (hasValidSession) {
      _status = AuthStatus.authenticated;
      _notificationHandler?.initializeAndRegisterToken();
    } else {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<void> register(String email, String password, String fullName) async {
    if (_status == AuthStatus.authenticating) return;

    _status = AuthStatus.authenticating;
    _error = null;
    notifyListeners();

    try {
      await _repository.register(
        RegisterRequest(email: email, password: password, fullName: fullName),
      );
      _pendingVerificationEmail = email;
      _status = AuthStatus.registered;
      _error = null;
      notifyListeners();
    } on AppFailure catch (failure) {
      _status = AuthStatus.authenticationFailure;
      _error = failure;
      notifyListeners();
    } catch (e) {
      _status = AuthStatus.authenticationFailure;
      _error = UnknownFailure(e.toString(), 'UNKNOWN_ERROR');
      notifyListeners();
    }
  }

  Future<void> verifyEmail(String code) async {
    if (_status == AuthStatus.authenticating) return;
    if (_pendingVerificationEmail == null) return;

    _status = AuthStatus.authenticating;
    _error = null;
    notifyListeners();

    try {
      await _repository.verifyEmail(
        VerifyEmailRequest(email: _pendingVerificationEmail!, code: code),
      );
      _status = AuthStatus.authenticated;
      _error = null;
      _pendingVerificationEmail = null;
      notifyListeners();
      _notificationHandler?.initializeAndRegisterToken();
    } on AppFailure catch (failure) {
      _status = AuthStatus.authenticationFailure;
      _error = failure;
      notifyListeners();
    } catch (e) {
      _status = AuthStatus.authenticationFailure;
      _error = UnknownFailure(e.toString(), 'UNKNOWN_ERROR');
      notifyListeners();
    }
  }

  Future<void> resendVerification() async {
    if (_pendingVerificationEmail == null) return;

    try {
      await _repository.resendVerification(_pendingVerificationEmail!);
    } on AppFailure catch (failure) {
      _error = failure;
      notifyListeners();
    }
  }

  Future<void> login(String email, String password) async {
    if (_status == AuthStatus.authenticating) return;

    _status = AuthStatus.authenticating;
    _error = null;
    notifyListeners();

    try {
      await _repository.login(LoginRequest(email: email, password: password));
      _status = AuthStatus.authenticated;
      _error = null;
      notifyListeners();
      _notificationHandler?.initializeAndRegisterToken();
    } on AppFailure catch (failure) {
      if (failure.message.toLowerCase().contains('belum diverifikasi')) {
        _pendingVerificationEmail = email;
        _status = AuthStatus.needsVerification;
      } else {
        _status = AuthStatus.authenticationFailure;
      }
      _error = failure;
      notifyListeners();
    } catch (e) {
      _status = AuthStatus.authenticationFailure;
      _error = UnknownFailure(e.toString(), 'UNKNOWN_ERROR');
      notifyListeners();
    }
  }

  Future<void> ssoLogin({
    required String provider,
    required String idToken,
    required String email,
    required String fullName,
  }) async {
    if (_status == AuthStatus.authenticating) return;

    _status = AuthStatus.authenticating;
    _error = null;
    notifyListeners();

    try {
      await _repository.ssoLogin(
        SsoRequest(
          provider: provider,
          idToken: idToken,
          email: email,
          fullName: fullName,
        ),
      );
      _status = AuthStatus.authenticated;
      _error = null;
      notifyListeners();
      _notificationHandler?.initializeAndRegisterToken();
    } on AppFailure catch (failure) {
      _status = AuthStatus.authenticationFailure;
      _error = failure;
      notifyListeners();
    } catch (e) {
      _status = AuthStatus.authenticationFailure;
      _error = UnknownFailure(e.toString(), 'UNKNOWN_ERROR');
      notifyListeners();
    }
  }

  Future<void> forgotPassword(String email) async {
    _status = AuthStatus.authenticating;
    _error = null;
    notifyListeners();

    try {
      await _repository.forgotPassword(email);
      _pendingVerificationEmail = email;
      _status = AuthStatus.unauthenticated;
      _error = null;
      notifyListeners();
    } on AppFailure catch (failure) {
      _status = AuthStatus.authenticationFailure;
      _error = failure;
      notifyListeners();
    } catch (e) {
      _status = AuthStatus.authenticationFailure;
      _error = UnknownFailure(e.toString(), 'UNKNOWN_ERROR');
      notifyListeners();
    }
  }

  Future<void> resetPassword(String email, String code, String newPassword) async {
    if (_status == AuthStatus.authenticating) return;

    _status = AuthStatus.authenticating;
    _error = null;
    notifyListeners();

    try {
      await _repository.resetPassword(
        ResetPasswordRequest(email: email, code: code, newPassword: newPassword),
      );
      _status = AuthStatus.authenticated;
      _error = null;
      _pendingVerificationEmail = null;
      notifyListeners();
      _notificationHandler?.initializeAndRegisterToken();
    } on AppFailure catch (failure) {
      _status = AuthStatus.authenticationFailure;
      _error = failure;
      notifyListeners();
    } catch (e) {
      _status = AuthStatus.authenticationFailure;
      _error = UnknownFailure(e.toString(), 'UNKNOWN_ERROR');
      notifyListeners();
    }
  }

  Future<void> logout() async {
    if (_status == AuthStatus.loggingOut ||
        _status == AuthStatus.unauthenticated) {
      return;
    }

    _status = AuthStatus.loggingOut;
    notifyListeners();

    await _notificationHandler?.unregisterToken();
    await _repository.logout();

    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  void forceSessionExpired() {
    // Persistent session: Auto-logout is disabled as requested.
    // User stays authenticated until they explicitly tap "Keluar" in Profile.
  }

  Future<void> loginAsDemo({
    String name = 'Pengguna Demo PRAKIRA',
    String email = 'user.demo@prakira.id',
  }) async {
    _status = AuthStatus.authenticating;
    _error = null;
    notifyListeners();

    try {
      await _sessionManager.saveSession(
        'mock_demo_access_token_${DateTime.now().millisecondsSinceEpoch}',
        'mock_demo_refresh_token',
      );
      await _sessionManager.saveUserProfile(
        name: name,
        email: email,
        provider: 'google',
      );
      _status = AuthStatus.authenticated;
      _error = null;
      notifyListeners();
    } catch (e) {
      _status = AuthStatus.authenticationFailure;
      _error = UnknownFailure(e.toString(), 'DEMO_LOGIN_FAILED');
      notifyListeners();
    }
  }

  void resetStatus() {
    _status = AuthStatus.unauthenticated;
    _error = null;
    notifyListeners();
  }
}
