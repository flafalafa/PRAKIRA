import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/models/api_response.dart';
import '../../../../core/errors/network_exceptions.dart';
import '../models/login_request.dart';
import '../models/register_request.dart';
import '../models/verify_email_request.dart';
import '../models/sso_request.dart';
import '../models/password_reset_request.dart';
import '../models/refresh_request.dart';
import '../models/auth_response.dart';

abstract class AuthRemoteDataSource {
  Future<SuccessResponse<AuthResponse>> login(LoginRequest request);
  Future<SuccessResponse<MessageResponse>> register(RegisterRequest request);
  Future<SuccessResponse<AuthResponse>> verifyEmail(VerifyEmailRequest request);
  Future<SuccessResponse<MessageResponse>> resendVerify(String email);
  Future<SuccessResponse<AuthResponse>> ssoLogin(SsoRequest request);
  Future<SuccessResponse<MessageResponse>> forgotPassword(String email);
  Future<SuccessResponse<AuthResponse>> resetPassword(ResetPasswordRequest request);
  Future<SuccessResponse<AuthResponse>> refresh(RefreshRequest request);
  Future<void> logout();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final ApiClient _apiClient;

  AuthRemoteDataSourceImpl({required ApiClient apiClient})
      : _apiClient = apiClient;

  @override
  Future<SuccessResponse<AuthResponse>> login(LoginRequest request) async {
    try {
      final response = await _apiClient.post('/auth/login', data: request.toJson());
      return SuccessResponse.fromJson(
        response.data,
        (json) => AuthResponse.fromJson(json as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      throw mapDioExceptionToNetworkException(e);
    }
  }

  @override
  Future<SuccessResponse<MessageResponse>> register(RegisterRequest request) async {
    try {
      final response = await _apiClient.post('/auth/register', data: request.toJson());
      return SuccessResponse.fromJson(
        response.data,
        (json) => MessageResponse.fromJson(json as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      throw mapDioExceptionToNetworkException(e);
    }
  }

  @override
  Future<SuccessResponse<AuthResponse>> verifyEmail(VerifyEmailRequest request) async {
    try {
      final response = await _apiClient.post('/auth/verify-email', data: request.toJson());
      return SuccessResponse.fromJson(
        response.data,
        (json) => AuthResponse.fromJson(json as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      throw mapDioExceptionToNetworkException(e);
    }
  }

  @override
  Future<SuccessResponse<MessageResponse>> resendVerify(String email) async {
    try {
      final response = await _apiClient.post('/auth/resend-verify', data: {'email': email});
      return SuccessResponse.fromJson(
        response.data,
        (json) => MessageResponse.fromJson(json as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      throw mapDioExceptionToNetworkException(e);
    }
  }

  @override
  Future<SuccessResponse<AuthResponse>> ssoLogin(SsoRequest request) async {
    try {
      final response = await _apiClient.post('/auth/sso', data: request.toJson());
      return SuccessResponse.fromJson(
        response.data,
        (json) => AuthResponse.fromJson(json as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      throw mapDioExceptionToNetworkException(e);
    }
  }

  @override
  Future<SuccessResponse<MessageResponse>> forgotPassword(String email) async {
    try {
      final response = await _apiClient.post('/auth/forgot-password', data: {'email': email});
      return SuccessResponse.fromJson(
        response.data,
        (json) => MessageResponse.fromJson(json as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      throw mapDioExceptionToNetworkException(e);
    }
  }

  @override
  Future<SuccessResponse<AuthResponse>> resetPassword(ResetPasswordRequest request) async {
    try {
      final response = await _apiClient.post('/auth/reset-password', data: request.toJson());
      return SuccessResponse.fromJson(
        response.data,
        (json) => AuthResponse.fromJson(json as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      throw mapDioExceptionToNetworkException(e);
    }
  }

  @override
  Future<SuccessResponse<AuthResponse>> refresh(RefreshRequest request) async {
    try {
      final response = await _apiClient.post('/auth/refresh', data: request.toJson());
      return SuccessResponse.fromJson(
        response.data,
        (json) => AuthResponse.fromJson(json as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      throw mapDioExceptionToNetworkException(e);
    }
  }

  @override
  Future<void> logout() async {}
}
