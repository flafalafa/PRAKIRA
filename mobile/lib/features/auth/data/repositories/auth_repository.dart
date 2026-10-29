import '../../../../core/errors/failure.dart';
import '../../../../core/errors/network_exceptions.dart';
import '../../../../core/storage/session_manager.dart';
import '../models/login_request.dart';
import '../models/register_request.dart';
import '../models/verify_email_request.dart';
import '../models/sso_request.dart';
import '../models/password_reset_request.dart';
import '../datasources/auth_remote_datasource.dart';

abstract class AuthRepository {
  Future<String> register(RegisterRequest request);
  Future<void> verifyEmail(VerifyEmailRequest request);
  Future<void> resendVerification(String email);
  Future<void> ssoLogin(SsoRequest request);
  Future<void> login(LoginRequest request);
  Future<void> forgotPassword(String email);
  Future<void> resetPassword(ResetPasswordRequest request);
  Future<void> logout();
}

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final SessionManager sessionManager;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.sessionManager,
  });

  @override
  Future<String> register(RegisterRequest request) async {
    try {
      final response = await remoteDataSource.register(request);
      return response.data.message;
    } on NetworkException catch (e) {
      throw mapExceptionToFailure(e);
    } catch (e) {
      throw UnknownFailure(e.toString(), 'UNKNOWN_ERROR');
    }
  }

  @override
  Future<void> verifyEmail(VerifyEmailRequest request) async {
    try {
      final response = await remoteDataSource.verifyEmail(request);
      await sessionManager.saveSession(
        response.data.accessToken,
        response.data.refreshToken,
      );
      await sessionManager.saveUserProfile(
        name: request.email.split('@').first,
        email: request.email,
        provider: 'local',
      );
    } on NetworkException catch (e) {
      throw mapExceptionToFailure(e);
    } catch (e) {
      throw UnknownFailure(e.toString(), 'UNKNOWN_ERROR');
    }
  }

  @override
  Future<void> resendVerification(String email) async {
    try {
      await remoteDataSource.resendVerify(email);
    } on NetworkException catch (e) {
      throw mapExceptionToFailure(e);
    } catch (e) {
      throw UnknownFailure(e.toString(), 'UNKNOWN_ERROR');
    }
  }

  @override
  Future<void> ssoLogin(SsoRequest request) async {
    try {
      final response = await remoteDataSource.ssoLogin(request);
      await sessionManager.saveSession(
        response.data.accessToken,
        response.data.refreshToken,
      );
      await sessionManager.saveUserProfile(
        name: response.data.fullName ?? request.fullName,
        email: response.data.email ?? request.email,
        provider: request.provider,
      );
    } on NetworkException catch (e) {
      throw mapExceptionToFailure(e);
    } catch (e) {
      throw UnknownFailure(e.toString(), 'UNKNOWN_ERROR');
    }
  }

  @override
  Future<void> login(LoginRequest request) async {
    try {
      final response = await remoteDataSource.login(request);
      await sessionManager.saveSession(
        response.data.accessToken,
        response.data.refreshToken,
      );
      await sessionManager.saveUserProfile(
        name: request.email.split('@').first,
        email: request.email,
        provider: 'local',
      );
    } on NetworkException catch (e) {
      throw mapExceptionToFailure(e);
    } catch (e) {
      throw UnknownFailure(e.toString(), 'UNKNOWN_ERROR');
    }
  }

  @override
  Future<void> forgotPassword(String email) async {
    try {
      await remoteDataSource.forgotPassword(email);
    } on NetworkException catch (e) {
      throw mapExceptionToFailure(e);
    } catch (e) {
      throw UnknownFailure(e.toString(), 'UNKNOWN_ERROR');
    }
  }

  @override
  Future<void> resetPassword(ResetPasswordRequest request) async {
    try {
      final response = await remoteDataSource.resetPassword(request);
      await sessionManager.saveSession(
        response.data.accessToken,
        response.data.refreshToken,
      );
      await sessionManager.saveUserProfile(
        name: request.email.split('@').first,
        email: request.email,
        provider: 'local',
      );
    } on NetworkException catch (e) {
      throw mapExceptionToFailure(e);
    } catch (e) {
      throw UnknownFailure(e.toString(), 'UNKNOWN_ERROR');
    }
  }

  @override
  Future<void> logout() async {
    try {
      await remoteDataSource.logout();
      await sessionManager.clearSession();
    } on NetworkException catch (e) {
      await sessionManager.clearSession();
      throw mapExceptionToFailure(e);
    } catch (e) {
      await sessionManager.clearSession();
      throw UnknownFailure(e.toString(), 'UNKNOWN_ERROR');
    }
  }
}
