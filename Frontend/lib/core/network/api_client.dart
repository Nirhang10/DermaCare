import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/secure_storage_service.dart';
import '../utils/constants.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(storage: ref.read(secureStorageServiceProvider));
});

class ApiClient {
  ApiClient({Dio? dio, SecureStorageService? storage})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: ApiConstants.baseUrl,
              connectTimeout: ApiConstants.connectTimeout,
              receiveTimeout: ApiConstants.receiveTimeout,
              sendTimeout: ApiConstants.sendTimeout,
              headers: const {'Content-Type': 'application/json'},
            ),
          ),
      _storage = storage ?? SecureStorageService();

  final Dio _dio;
  final SecureStorageService _storage;

  Future<Response<T>> getPublic<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) {
    return _dio.get<T>(path, queryParameters: queryParameters);
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    return _dio.get<T>(
      path,
      queryParameters: queryParameters,
      options: await _authorizedOptions(),
    );
  }

  Future<Response<T>> post<T>(String path, {Object? data}) async {
    return _dio.post<T>(path, data: data, options: await _authorizedOptions());
  }

  Future<Response<T>> patch<T>(String path, {Object? data}) async {
    return _dio.patch<T>(path, data: data, options: await _authorizedOptions());
  }

  Future<Response<T>> put<T>(String path, {Object? data}) async {
    return _dio.put<T>(path, data: data, options: await _authorizedOptions());
  }

  Future<Response<T>> delete<T>(String path, {Object? data}) async {
    return _dio.delete<T>(
      path,
      data: data,
      options: await _authorizedOptions(),
    );
  }

  Future<Options> _authorizedOptions() async {
    final accessToken = await _storage.getAccessToken();
    if (accessToken == null || accessToken.isEmpty) {
      throw StateError('You must be signed in to access this data.');
    }

    return Options(headers: {'Authorization': 'Bearer $accessToken'});
  }
}
