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
      _storage = storage ?? SecureStorageService() {
    _dio.interceptors.add(
      QueuedInterceptorsWrapper(
        onError: (error, handler) async {
          if (error.response?.statusCode != 401 ||
              error.requestOptions.extra['_sessionRetry'] == true) {
            handler.next(error);
            return;
          }

          final refreshToken = await _storage.getRefreshToken();
          if (refreshToken == null || refreshToken.isEmpty) {
            await _storage.clearAll();
            handler.reject(_sessionExpiredException(error));
            return;
          }

          try {
            final refreshResponse = await _dio.post<Map<String, dynamic>>(
              '/auth/token/refresh/',
              data: {'refresh': refreshToken},
              options: Options(extra: {'_sessionRetry': true}),
            );
            final data = refreshResponse.data;
            final accessToken = data?['access']?.toString();
            final rotatedRefreshToken = data?['refresh']?.toString();
            if (accessToken == null || accessToken.isEmpty) {
              throw StateError('The refresh response has no access token.');
            }

            await _storage.saveAccessToken(accessToken);
            if (rotatedRefreshToken != null && rotatedRefreshToken.isNotEmpty) {
              await _storage.saveRefreshToken(rotatedRefreshToken);
            }

            final options = error.requestOptions;
            options.headers['Authorization'] = 'Bearer $accessToken';
            options.extra['_sessionRetry'] = true;
            handler.resolve(await _dio.fetch<Map<String, dynamic>>(options));
          } catch (_) {
            await _storage.clearAll();
            handler.reject(_sessionExpiredException(error));
          }
        },
      ),
    );
  }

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

  Future<Response<T>> postMultipart<T>(
    String path, {
    required FormData formData,
  }) async {
    final options = await _authorizedOptions();
    options.contentType = 'multipart/form-data';
    return _dio.post<T>(path, data: formData, options: options);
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

  DioException _sessionExpiredException(DioException original) {
    return DioException(
      requestOptions: original.requestOptions,
      response: Response<dynamic>(
        requestOptions: original.requestOptions,
        statusCode: 401,
        data: {
          'error': {
            'code': 'session_expired',
            'message':
                'Your session has expired. Please sign in again to continue.',
            'details': null,
          },
        },
      ),
      type: DioExceptionType.badResponse,
    );
  }
}
