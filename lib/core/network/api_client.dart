import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../constants/app_constants.dart';

/// Custom logging interceptor for API requests and responses
class LoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('╔══════════════════════════════════════════════════════════╗');
    debugPrint('║ 🌐 REQUEST: ${options.method.toUpperCase()} ${options.uri}');
    debugPrint('╠══════════════════════════════════════════════════════════╣');
    debugPrint('║ Headers: ${options.headers}');
    if (options.queryParameters.isNotEmpty) {
      debugPrint('║ Query Parameters: ${options.queryParameters}');
    }
    if (options.data != null) {
      debugPrint('║ Body: ${options.data}');
    }
    debugPrint('╚══════════════════════════════════════════════════════════╝');
    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    debugPrint('╔══════════════════════════════════════════════════════════╗');
    debugPrint('║ ✅ RESPONSE [${response.statusCode}]: ${response.requestOptions.uri}');
    debugPrint('╠══════════════════════════════════════════════════════════╣');
    debugPrint('║ Data: ${response.data}');
    debugPrint('╚══════════════════════════════════════════════════════════╝');
    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint('╔══════════════════════════════════════════════════════════╗');
    debugPrint('║ ❌ ERROR [${err.response?.statusCode}]: ${err.requestOptions.uri}');
    debugPrint('╠══════════════════════════════════════════════════════════╣');
    debugPrint('║ Message: ${err.message}');
    debugPrint('║ Error: ${err.error}');
    if (err.response?.data != null) {
      debugPrint('║ Response Data: ${err.response?.data}');
    }
    debugPrint('╚══════════════════════════════════════════════════════════╝');
    super.onError(err, handler);
  }
}

/// Error interceptor for handling API errors and token refresh
class ErrorInterceptor extends Interceptor {
  final VoidCallback? onUnauthorized;

  ErrorInterceptor({this.onUnauthorized});

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        throw TimeoutException(requestOptions: err.requestOptions);

      case DioExceptionType.badResponse:
        _handleResponseError(err);
        break;

      case DioExceptionType.connectionError:
        throw NoInternetException(requestOptions: err.requestOptions);

      case DioExceptionType.cancel:
        // Request was cancelled, no need to handle
        break;

      case DioExceptionType.unknown:
      case DioExceptionType.badCertificate:
      default:
        throw UnknownApiException(
          message: err.message ?? 'Unknown error occurred',
          requestOptions: err.requestOptions,
        );
    }
    super.onError(err, handler);
  }

  void _handleResponseError(DioException err) {
    final statusCode = err.response?.statusCode;
    final data = err.response?.data;

    switch (statusCode) {
      case 400:
        throw BadRequestException(
          message: _extractMessage(data, 'Bad request'),
          requestOptions: err.requestOptions,
        );
      case 401:
        onUnauthorized?.call();
        throw UnauthorizedException(
          message: _extractMessage(data, 'Unauthorized'),
          requestOptions: err.requestOptions,
        );
      case 403:
        throw ForbiddenException(
          message: _extractMessage(data, 'Forbidden'),
          requestOptions: err.requestOptions,
        );
      case 404:
        throw NotFoundException(
          message: _extractMessage(data, 'Resource not found'),
          requestOptions: err.requestOptions,
        );
      case 409:
        throw ConflictException(
          message: _extractMessage(data, 'Conflict occurred'),
          requestOptions: err.requestOptions,
        );
      case 422:
        throw ValidationException(
          message: _extractMessage(data, 'Validation failed'),
          errors: data is Map ? data['errors'] : null,
          requestOptions: err.requestOptions,
        );
      case 500:
      case 502:
      case 503:
      case 504:
        throw ServerException(
          message: _extractMessage(data, 'Server error'),
          statusCode: statusCode,
          requestOptions: err.requestOptions,
        );
      default:
        throw ApiException(
          message: _extractMessage(data, 'Something went wrong'),
          statusCode: statusCode,
          requestOptions: err.requestOptions,
        );
    }
  }

  String _extractMessage(dynamic data, String defaultMessage) {
    if (data is Map) {
      return data['message']?.toString() ??
          data['error']?.toString() ??
          defaultMessage;
    }
    return defaultMessage;
  }
}

/// Auth interceptor for adding authentication headers
class AuthInterceptor extends Interceptor {
  String? _authToken;

  void setToken(String? token) {
    _authToken = token;
  }

  void clearToken() {
    _authToken = null;
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // Add auth token if available
    if (_authToken != null && _authToken!.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $_authToken';
    }
    
    // Add default headers
    options.headers['Accept'] = 'application/json';
    options.headers['Content-Type'] = 'application/json';
    
    super.onRequest(options, handler);
  }
}

/// Retry interceptor for handling failed requests
class RetryInterceptor extends Interceptor {
  final Dio dio;
  final int retries;
  final Duration retryDelay;

  RetryInterceptor({
    required this.dio,
    this.retries = 3,
    this.retryDelay = const Duration(seconds: 1),
  });

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (_shouldRetry(err) && retries > 0) {
      await Future.delayed(retryDelay);
      
      try {
        final response = await dio.request(
          err.requestOptions.path,
          data: err.requestOptions.data,
          queryParameters: err.requestOptions.queryParameters,
          options: Options(
            method: err.requestOptions.method,
            headers: err.requestOptions.headers,
          ),
        );
        return handler.resolve(response);
      } catch (e) {
        // Retry failed, continue with error
      }
    }
    return super.onError(err, handler);
  }

  bool _shouldRetry(DioException error) {
    return error.type == DioExceptionType.connectionError ||
           error.type == DioExceptionType.connectionTimeout ||
           error.type == DioExceptionType.receiveTimeout ||
           (error.response?.statusCode ?? 0) >= 500;
  }
}

/// Main API Client for JSONPlaceholder API
class ApiClient {
  late final Dio _dio;
  static ApiClient? _instance;
  final AuthInterceptor _authInterceptor = AuthInterceptor();

  ApiClient._internal({
    String? baseUrl,
    Duration? connectTimeout,
    Duration? receiveTimeout,
    Duration? sendTimeout,
    VoidCallback? onUnauthorized,
    bool enableLogging = true,
    bool enableRetry = true,
  }) {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl ?? 'https://jsonplaceholder.typicode.com',
        connectTimeout: connectTimeout ?? 
            const Duration(milliseconds: AppConstants.connectTimeout),
        receiveTimeout: receiveTimeout ?? 
            const Duration(milliseconds: AppConstants.receiveTimeout),
        sendTimeout: sendTimeout ?? 
            const Duration(milliseconds: AppConstants.sendTimeout),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        validateStatus: (status) => status != null && status < 500,
      ),
    );

    // Add interceptors in order
    final interceptors = <Interceptor>[];
    
    // Logging interceptor first to log original request
    if (enableLogging && kDebugMode) {
      interceptors.add(LoggingInterceptor());
    }
    
    // Auth interceptor
    interceptors.add(_authInterceptor);
    
    // Retry interceptor
    if (enableRetry) {
      interceptors.add(RetryInterceptor(dio: _dio));
    }
    
    // Error interceptor last to handle all errors
    interceptors.add(ErrorInterceptor(onUnauthorized: onUnauthorized));
    
    _dio.interceptors.addAll(interceptors);
  }

  /// Factory constructor with singleton pattern
  factory ApiClient({
    String? baseUrl,
    Duration? connectTimeout,
    Duration? receiveTimeout,
    Duration? sendTimeout,
    VoidCallback? onUnauthorized,
    bool enableLogging = true,
    bool enableRetry = true,
  }) {
    _instance ??= ApiClient._internal(
      baseUrl: baseUrl,
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
      sendTimeout: sendTimeout,
      onUnauthorized: onUnauthorized,
      enableLogging: enableLogging,
      enableRetry: enableRetry,
    );
    return _instance!;
  }

  /// Reset singleton instance (useful for testing)
  static void reset() {
    _instance = null;
  }

  /// Get Dio instance
  Dio get dio => _dio;

  /// Set authentication token
  void setAuthToken(String? token) {
    _authInterceptor.setToken(token);
  }

  /// Clear authentication token
  void clearAuthToken() {
    _authInterceptor.clearToken();
  }

  /// GET request
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    void Function(int, int)? onReceiveProgress,
  }) async {
    return _dio.get<T>(
      path,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
      onReceiveProgress: onReceiveProgress,
    );
  }

  /// POST request
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    void Function(int, int)? onSendProgress,
    void Function(int, int)? onReceiveProgress,
  }) async {
    return _dio.post<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );
  }

  /// PUT request
  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    void Function(int, int)? onSendProgress,
    void Function(int, int)? onReceiveProgress,
  }) async {
    return _dio.put<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );
  }

  /// PATCH request
  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    return _dio.patch<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
  }

  /// DELETE request
  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    return _dio.delete<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    );
  }

  /// Download file
  Future<Response<dynamic>> download(
    String urlPath,
    dynamic savePath, {
    ProgressCallback? onReceiveProgress,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool deleteOnError = true,
    String lengthHeader = Headers.contentLengthHeader,
    Object? data,
    Options? options,
  }) async {
    return _dio.download(
      urlPath,
      savePath,
      onReceiveProgress: onReceiveProgress,
      queryParameters: queryParameters,
      cancelToken: cancelToken,
      deleteOnError: deleteOnError,
      lengthHeader: lengthHeader,
      data: data,
      options: options,
    );
  }

  /// Upload file
  Future<Response<T>> upload<T>(
    String path, {
    required FormData data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    void Function(int, int)? onSendProgress,
  }) async {
    return _dio.post<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options?.copyWith(
        contentType: 'multipart/form-data',
      ) ?? Options(contentType: 'multipart/form-data'),
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
    );
  }
}

// ============== Custom Exception Classes ==============

class ApiException extends DioException {
  final String message;
  final int? statusCode;

  ApiException({
    required this.message,
    this.statusCode,
    required super.requestOptions,
  }) : super(message: message);

  @override
  String toString() => 'ApiException: $message (Status: $statusCode)';
}

class TimeoutException extends ApiException {
  TimeoutException({required super.requestOptions})
      : super(
          message: 'Connection timeout. Please try again.',
          statusCode: 408,
        );
}

class NoInternetException extends ApiException {
  NoInternetException({required super.requestOptions})
      : super(
          message: 'No internet connection. Please check your network.',
          statusCode: 0,
        );
}

class BadRequestException extends ApiException {
  BadRequestException({required super.message, required super.requestOptions})
      : super(statusCode: 400);
}

class UnauthorizedException extends ApiException {
  UnauthorizedException({required super.message, required super.requestOptions})
      : super(statusCode: 401);
}

class ForbiddenException extends ApiException {
  ForbiddenException({required super.message, required super.requestOptions})
      : super(statusCode: 403);
}

class NotFoundException extends ApiException {
  NotFoundException({required super.message, required super.requestOptions})
      : super(statusCode: 404);
}

class ConflictException extends ApiException {
  ConflictException({required super.message, required super.requestOptions})
      : super(statusCode: 409);
}

class ValidationException extends ApiException {
  final Map<String, dynamic>? errors;

  ValidationException({
    required super.message,
    this.errors,
    required super.requestOptions,
  }) : super(statusCode: 422);

  @override
  String toString() => 'ValidationException: $message, Errors: $errors';
}

class ServerException extends ApiException {
  ServerException({
    required super.message,
    required super.statusCode,
    required super.requestOptions,
  });

  @override
  String toString() => 'ServerException: $message (Status: $statusCode)';
}

class UnknownApiException extends ApiException {
  UnknownApiException({
    required super.message,
    required super.requestOptions,
  }) : super(statusCode: null);
}