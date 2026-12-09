import 'package:flutter_test/flutter_test.dart';
import 'package:flood_guardian/core/errors/failure.dart';
import 'package:flood_guardian/core/errors/network_exceptions.dart';
import 'package:flood_guardian/core/storage/secure_token_storage.dart';
import 'package:flood_guardian/core/storage/session_manager.dart';
import 'package:flood_guardian/features/auth/data/models/login_request.dart';
import 'package:flood_guardian/features/auth/data/models/register_request.dart';
import 'package:flood_guardian/features/auth/data/models/verify_email_request.dart';
import 'package:flood_guardian/features/auth/data/models/sso_request.dart';
import 'package:flood_guardian/features/auth/data/models/password_reset_request.dart';
import 'package:flood_guardian/features/auth/data/models/refresh_request.dart';
import 'package:flood_guardian/features/auth/data/models/auth_response.dart';
import 'package:flood_guardian/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:flood_guardian/features/auth/data/repositories/auth_repository.dart';
import 'package:flood_guardian/features/auth/presentation/controllers/auth_controller.dart';
import 'package:flood_guardian/core/network/models/api_response.dart';
import 'package:flood_guardian/core/network/models/api_meta.dart';

class MockSecureTokenStorage implements SecureTokenStorage {
  String? _token;
  String? _refresh;
  String? _userName;
  String? _userEmail;
  String? _authProvider;

  @override
  Future<void> saveAccessToken(String token) async { _token = token; }
  @override
  Future<String?> getAccessToken() async { return _token; }
  @override
  Future<void> deleteAccessToken() async { _token = null; }
  @override
  Future<void> saveRefreshToken(String token) async { _refresh = token; }
  @override
  Future<String?> getRefreshToken() async { return _refresh; }
  @override
  Future<void> deleteRefreshToken() async { _refresh = null; }
  @override
  Future<void> saveUserName(String name) async { _userName = name; }
  @override
  Future<String?> getUserName() async { return _userName; }
  @override
  Future<void> saveUserEmail(String email) async { _userEmail = email; }
  @override
  Future<String?> getUserEmail() async { return _userEmail; }
  @override
  Future<void> saveAuthProvider(String provider) async { _authProvider = provider; }
  @override
  Future<String?> getAuthProvider() async { return _authProvider; }
  @override
  Future<void> clearAll() async {
    _token = null; _refresh = null; _userName = null; _userEmail = null; _authProvider = null;
  }
}

class MockAuthRemoteDataSource implements AuthRemoteDataSource {
  bool shouldThrow = false;
  bool networkFailure = false;
  bool shouldFailLogout = false;

  @override
  Future<SuccessResponse<AuthResponse>> login(LoginRequest request) async {
    if (networkFailure) throw ServerException(message: 'Server error');
    if (shouldThrow || request.password == 'wrong_password') {
      throw UnauthorizedException(message: 'Invalid credentials');
    }
    return SuccessResponse(
      success: true,
      data: const AuthResponse(
        accessToken: 'test_token', tokenType: 'bearer',
        accessTokenExpiresIn: 3600, refreshToken: 'test_refresh',
      ),
      meta: const ApiMeta(), requestId: 'req-1',
      timestamp: DateTime.now(), version: '1',
    );
  }

  @override
  Future<SuccessResponse<MessageResponse>> register(RegisterRequest request) async {
    return SuccessResponse(
      success: true,
      data: const MessageResponse(message: 'Verification sent'),
      meta: const ApiMeta(), requestId: 'req-r',
      timestamp: DateTime.now(), version: '1',
    );
  }

  @override
  Future<SuccessResponse<AuthResponse>> verifyEmail(VerifyEmailRequest request) async {
    return SuccessResponse(
      success: true,
      data: const AuthResponse(
        accessToken: 'verified_token', tokenType: 'bearer',
        accessTokenExpiresIn: 3600, refreshToken: 'verified_refresh',
      ),
      meta: const ApiMeta(), requestId: 'req-v',
      timestamp: DateTime.now(), version: '1',
    );
  }

  @override
  Future<SuccessResponse<MessageResponse>> resendVerify(String email) async {
    return SuccessResponse(
      success: true,
      data: const MessageResponse(message: 'Code resent'),
      meta: const ApiMeta(), requestId: 'req-rv',
      timestamp: DateTime.now(), version: '1',
    );
  }

  @override
  Future<SuccessResponse<AuthResponse>> ssoLogin(SsoRequest request) async {
    return SuccessResponse(
      success: true,
      data: const AuthResponse(
        accessToken: 'sso_token', tokenType: 'bearer',
        accessTokenExpiresIn: 3600, refreshToken: 'sso_refresh',
        fullName: 'Test User', email: 'test@test.com', provider: 'google',
      ),
      meta: const ApiMeta(), requestId: 'req-sso',
      timestamp: DateTime.now(), version: '1',
    );
  }

  @override
  Future<SuccessResponse<MessageResponse>> forgotPassword(String email) async {
    return SuccessResponse(
      success: true,
      data: const MessageResponse(message: 'Reset sent'),
      meta: const ApiMeta(), requestId: 'req-fp',
      timestamp: DateTime.now(), version: '1',
    );
  }

  @override
  Future<SuccessResponse<AuthResponse>> resetPassword(ResetPasswordRequest request) async {
    return SuccessResponse(
      success: true,
      data: const AuthResponse(
        accessToken: 'reset_token', tokenType: 'bearer',
        accessTokenExpiresIn: 3600, refreshToken: 'reset_refresh',
      ),
      meta: const ApiMeta(), requestId: 'req-rp',
      timestamp: DateTime.now(), version: '1',
    );
  }

  @override
  Future<SuccessResponse<AuthResponse>> refresh(RefreshRequest request) async {
    return SuccessResponse(
      success: true,
      data: const AuthResponse(
        accessToken: 'new_token', tokenType: 'bearer',
        accessTokenExpiresIn: 3600, refreshToken: 'new_refresh',
      ),
      meta: const ApiMeta(), requestId: 'req-2',
      timestamp: DateTime.now(), version: '1',
    );
  }

  @override
  Future<void> logout() async {
    if (shouldFailLogout) throw ServerException(message: 'Network error during logout');
  }
}

void main() {
  group('Auth Layer Tests', () {
    late MockSecureTokenStorage mockStorage;
    late SessionManager sessionManager;
    late MockAuthRemoteDataSource mockRemoteDataSource;
    late AuthRepositoryImpl authRepository;
    late AuthController authController;

    setUp(() {
      mockStorage = MockSecureTokenStorage();
      sessionManager = SessionManager(storage: mockStorage);
      mockRemoteDataSource = MockAuthRemoteDataSource();
      authRepository = AuthRepositoryImpl(
        remoteDataSource: mockRemoteDataSource,
        sessionManager: sessionManager,
      );
      authController = AuthController(
        repository: authRepository,
        sessionManager: sessionManager,
      );
    });

    test('SessionManager initializes and restores session', () async {
      await mockStorage.saveAccessToken('existing_token');
      await mockStorage.saveRefreshToken('existing_refresh');
      await sessionManager.initialize();
      expect(await sessionManager.getToken(), 'existing_token');
      expect(await sessionManager.hasValidSession(), isTrue);
    });

    test('SessionManager hasValidSession returns false without tokens even if profile exists', () async {
      await mockStorage.saveUserName('Saved Name');
      await mockStorage.saveUserEmail('saved@prakira.id');
      await sessionManager.initialize();
      expect(await sessionManager.hasValidSession(), isFalse);
    });

    test('AuthRepository login success saves token', () async {
      const request = LoginRequest(email: 'user@test.com', password: 'password');
      await authRepository.login(request);
      expect(await mockStorage.getAccessToken(), 'test_token');
      expect(await mockStorage.getRefreshToken(), 'test_refresh');
    });

    test('AuthRepository login failure does not save token', () async {
      const request = LoginRequest(email: 'user@test.com', password: 'wrong_password');
      try {
        await authRepository.login(request);
        fail('Should throw AppFailure');
      } catch (e) {
        expect(e, isA<AppFailure>());
      }
      expect(await mockStorage.getAccessToken(), isNull);
    });

    test('AuthRepository logout clears local session even if backend fails', () async {
      await sessionManager.saveSession('token_123', 'refresh_123');
      mockRemoteDataSource.shouldFailLogout = true;
      try {
        await authRepository.logout();
        fail('Should throw AppFailure');
      } catch (e) {
        expect(e, isA<AppFailure>());
      }
      expect(await mockStorage.getAccessToken(), isNull);
      expect(await mockStorage.getRefreshToken(), isNull);
    });

    test('AuthController state transitions during successful login', () async {
      expect(authController.status, AuthStatus.unauthenticated);
      final loginFuture = authController.login('user@test.com', 'password');
      expect(authController.status, AuthStatus.authenticating);
      await loginFuture;
      expect(authController.status, AuthStatus.authenticated);
      expect(authController.error, isNull);
    });

    test('AuthController state transitions during failed login', () async {
      expect(authController.status, AuthStatus.unauthenticated);
      await authController.login('user@test.com', 'wrong_password');
      expect(authController.status, AuthStatus.authenticationFailure);
      expect(authController.error, isA<UnauthorizedFailure>());
    });

    test('AuthController restoreSession handles existing session', () async {
      await mockStorage.saveAccessToken('token');
      await mockStorage.saveRefreshToken('refresh');
      await authController.restoreSession();
      expect(authController.status, AuthStatus.authenticated);
    });

    test('AuthController logout clears state', () async {
      await authController.login('user@test.com', 'password');
      expect(authController.status, AuthStatus.authenticated);
      await authController.logout();
      expect(authController.status, AuthStatus.unauthenticated);
      expect(await sessionManager.hasValidSession(), isFalse);
    });

    test('AuthController register transitions to registered state', () async {
      await authController.register('test@test.com', 'password123', 'Test User');
      expect(authController.status, AuthStatus.registered);
      expect(authController.pendingVerificationEmail, 'test@test.com');
    });

    test('AuthController loginAsDemo creates local authenticated demo session', () async {
      expect(authController.status, AuthStatus.unauthenticated);
      await authController.loginAsDemo();
      expect(authController.status, AuthStatus.authenticated);
      expect(authController.error, isNull);
      expect(await sessionManager.hasValidSession(), isTrue);
      expect(sessionManager.userEmail, 'user.demo@prakira.id');
    });
  });
}
