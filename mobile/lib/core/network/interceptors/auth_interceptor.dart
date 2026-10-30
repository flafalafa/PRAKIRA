import 'package:dio/dio.dart';
import 'dart:async';
import '../../storage/session_manager.dart';
import '../models/api_response.dart';
import '../../../features/auth/data/models/auth_response.dart';
import '../../../app/config/app_config.dart';

class AuthInterceptor extends Interceptor {
  final SessionManager sessionManager;
  final Dio _dio;

  bool _isRefreshing = false;
  final List<Map<String, dynamic>> _queuedRequests = [];

  AuthInterceptor(this.sessionManager, this._dio);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // 1. Never refresh or inject token for login/refresh
    if (options.path.contains('/auth/login') ||
        options.path.contains('/auth/refresh')) {
      return handler.next(options);
    }

    final token = await sessionManager.getToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    return handler.next(options);
  }

  @override
  Future<void> onError(
      DioException err, ErrorInterceptorHandler handler) async {
    // If it's a 401 and not a login/refresh path
    if (err.response?.statusCode == 401 &&
        !(err.requestOptions.path.contains('/auth/login') ||
            err.requestOptions.path.contains('/auth/refresh'))) {
      // 2. Maximum refresh attempt per original request: ONE
      if (err.requestOptions.extra.containsKey('isRetry')) {
        return handler.next(err);
      }

      final refreshToken = await sessionManager.getRefreshToken();

      // If we have no refresh token, we cannot refresh
      if (refreshToken == null || refreshToken.isEmpty) {
        await _clearSessionAndReject(err, handler);
        return;
      }

      // 5. Concurrent requests receiving HTTP 401 must wait
      if (_isRefreshing) {
        final completer = Completer<Response>();
        _queuedRequests.add({
          'options': err.requestOptions,
          'handler': handler,
          'completer': completer,
        });
        return completer.future.then((value) => null).catchError((e) => null);
      }

      _isRefreshing = true;

      try {
        // 4. Only ONE refresh request may execute simultaneously
        final refreshDio = Dio(BaseOptions(
          baseUrl: '${AppConfig.apiBaseUrl}${AppConfig.apiVersion}',
          connectTimeout:
              const Duration(milliseconds: AppConfig.connectTimeout),
          receiveTimeout:
              const Duration(milliseconds: AppConfig.receiveTimeout),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ));

        final response = await refreshDio.post(
          '/auth/refresh',
          data: {'refresh_token': refreshToken},
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          final successResponse = SuccessResponse.fromJson(
            response.data,
            (json) => AuthResponse.fromJson(json as Map<String, dynamic>),
          );

          // 6. Store new tokens securely
          await sessionManager.saveSession(
            successResponse.data.accessToken,
            successResponse.data.refreshToken,
          );

          // 6. Retry original request
          err.requestOptions.headers['Authorization'] =
              'Bearer ${successResponse.data.accessToken}';
          err.requestOptions.extra['isRetry'] = true;

          final originalResponse = await _dio.fetch(err.requestOptions);
          handler.resolve(originalResponse);

          // Retry all queued requests
          for (var req in _queuedRequests) {
            final options = req['options'] as RequestOptions;
            final reqHandler = req['handler'] as ErrorInterceptorHandler;
            final completer = req['completer'] as Completer<Response>;

            options.headers['Authorization'] =
                'Bearer ${successResponse.data.accessToken}';
            options.extra['isRetry'] = true;

            _dio.fetch(options).then((res) {
              reqHandler.resolve(res);
              completer.complete(res);
            }).catchError((e) {
              reqHandler.next(e is DioException
                  ? e
                  : DioException(requestOptions: options, error: e));
              completer.completeError(e);
            });
          }
          _queuedRequests.clear();
        } else {
          await _clearSessionAndReject(err, handler);
        }
      } catch (e) {
        // 7. If refresh fails: Clear tokens, reject queued requests
        await _clearSessionAndReject(err, handler);
      } finally {
        _isRefreshing = false;
      }
      return;
    }

    return handler.next(err);
  }

  Future<void> _clearSessionAndReject(
      DioException err, ErrorInterceptorHandler handler) async {
    // Note: PRAKIRA uses persistent sessions. We DO NOT clear the session
    // or log out the user on temporary auth or refresh errors.
    // The user will remain logged in until explicitly tapping "Keluar" in Profile.
    handler.next(err);

    for (var req in _queuedRequests) {
      final reqHandler = req['handler'] as ErrorInterceptorHandler;
      final completer = req['completer'] as Completer<Response>;

      final queueErr = DioException(
        requestOptions: req['options'] as RequestOptions,
        error: 'Sesi jaringan sementara terhambat',
        type: DioExceptionType.cancel,
      );

      reqHandler.next(queueErr);
      completer.completeError(queueErr);
    }
    _queuedRequests.clear();
  }
}
