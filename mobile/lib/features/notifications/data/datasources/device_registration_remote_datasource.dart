import 'dart:io';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/models/api_response.dart';
import 'package:dio/dio.dart';
import '../../../../core/errors/network_exceptions.dart';

abstract class DeviceRegistrationRemoteDataSource {
  Future<SuccessResponse<Map<String, dynamic>>> registerDeviceToken(String token);
  Future<SuccessResponse<Map<String, dynamic>>> unregisterDeviceToken(String token);
}

class DeviceRegistrationRemoteDataSourceImpl implements DeviceRegistrationRemoteDataSource {
  final ApiClient apiClient;

  DeviceRegistrationRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<SuccessResponse<Map<String, dynamic>>> registerDeviceToken(String token) async {
    try {
      String platform = 'WEB';
      if (Platform.isAndroid) platform = 'ANDROID';
      if (Platform.isIOS) platform = 'IOS';

      final response = await apiClient.post(
        '/devices/register',
        data: {
          'token': token,
          'platform': platform,
        },
      );
      
      return SuccessResponse.fromJson(
        response.data,
        (json) => json as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw mapDioExceptionToNetworkException(e);
    }
  }

  @override
  Future<SuccessResponse<Map<String, dynamic>>> unregisterDeviceToken(String token) async {
    try {
      final response = await apiClient.post(
        '/devices/unregister',
        data: {
          'token': token,
        },
      );

      return SuccessResponse.fromJson(
        response.data,
        (json) => json as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw mapDioExceptionToNetworkException(e);
    }
  }
}
