import 'dart:developer';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:food_run/network/api_exception.dart';

class HttpClient {
  late final Dio _dio;

  HttpClient._privateConstructor() {
    _dio = Dio(BaseOptions(
      headers: {
        'Content-Type': 'application/json',
      },
      validateStatus: (status) {
        return status != null && status < 500;
      },
    ));

    _setupInterceptors();
  }

  static final HttpClient _instance = HttpClient._privateConstructor();

  factory HttpClient() {
    return _instance;
  }

  void _setupInterceptors() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        log('${options.method} ${options.uri}');
        log('Headers: ${options.headers}');
        if (options.data != null) {
          log('Body: ${options.data}');
        }
        return handler.next(options);
      },
      onResponse: (response, handler) {
        log('Response ${response.statusCode}: ${response.requestOptions.uri}');
        return handler.next(response);
      },
      onError: (error, handler) {
        log('Error: ${error.message}');
        return handler.next(error);
      },
    ));

    _dio.interceptors.add(ErrorInterceptor());
  }

  void setAuthToken(String token) {
    _dio.options.headers['Authorization'] = 'Token $token';
  }

  void clearAuthToken() {
    _dio.options.headers.remove('Authorization');
  }

  Future<dynamic> getRequest({
    required String url,
    String? token,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.get(
        url,
        queryParameters: queryParameters,
        options: _mergeOptions(options, token),
        cancelToken: cancelToken,
      );
      return _processResponse(response);
    } on DioException catch (e) {
      // Перехватываем и трансформируем ошибку
      throw _transformDioExceptionToCustom(e);
    }
  }

  Future<dynamic> postRequest(
    String url, {
    dynamic data,
    String? token,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.post(
        url,
        data: data,
        queryParameters: queryParameters,
        options: _mergeOptions(options, token),
        cancelToken: cancelToken,
      );
      return _processResponse(response);
    } on DioException catch (e) {
      throw _transformDioExceptionToCustom(e);
    }
  }

  Future<dynamic> patchRequest({
    required String url,
    dynamic data,
    String? token,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.patch(
        url,
        data: data,
        queryParameters: queryParameters,
        options: _mergeOptions(options, token),
        cancelToken: cancelToken,
      );
      return _processResponse(response);
    } on DioException catch (e) {
      throw _transformDioExceptionToCustom(e);
    }
  }

  Future<dynamic> deleteRequest(
    String url, {
    dynamic data,
    String? token,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.delete(
        url,
        data: data,
        queryParameters: queryParameters,
        options: _mergeOptions(options, token),
        cancelToken: cancelToken,
      );
      return _processResponse(response);
    } on DioException catch (e) {
      throw _transformDioExceptionToCustom(e);
    }
  }

  Future<dynamic> putRequest(
    String url, {
    dynamic data,
    String? token,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.put(
        url,
        data: data,
        queryParameters: queryParameters,
        options: _mergeOptions(options, token),
        cancelToken: cancelToken,
      );
      return _processResponse(response);
    } on DioException catch (e) {
      throw _transformDioExceptionToCustom(e);
    }
  }

  Future<dynamic> downloadRequest({
    required String url,
    required String savePath,
    String? token,
    CancelToken? cancelToken,
    void Function(int, int)? onReceiveProgress,
  }) async {
    try {
      final response = await _dio.download(
        url,
        savePath,
        options: _mergeOptions(null, token),
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      );
      return _processResponse(response);
    } on DioException catch (e) {
      throw _transformDioExceptionToCustom(e);
    }
  }

  Future<dynamic> uploadRequest({
    required String url,
    required FormData formData,
    String? token,
    CancelToken? cancelToken,
    void Function(int, int)? onSendProgress,
  }) async {
    try {
      final response = await _dio.post(
        url,
        data: formData,
        options: _mergeOptions(null, token),
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
      );
      return _processResponse(response);
    } on DioException catch (e) {
      throw _transformDioExceptionToCustom(e);
    }
  }

  Options _mergeOptions(Options? options, String? token) {
    final mergedOptions = (options ?? Options()).copyWith();
    
    if (token != null) {
      mergedOptions.headers ??= {};
      mergedOptions.headers!['Authorization'] = 'Token $token';
    }
    
    return mergedOptions;
  }

  dynamic _processResponse(Response response) {
    final statusCode = response.statusCode;
    
    if (statusCode != null && statusCode >= 200 && statusCode < 300) {
      if (response.data == null || response.data.toString().isEmpty) {
        return '';
      }
      return response.data;
    }
    
    if (statusCode != null && statusCode >= 400 && statusCode < 500) {
      throw ClientErrorException(error: response.data);
    } else if (statusCode != null && statusCode >= 500 && statusCode < 600) {
      throw ServerErrorException(error: response.data);
    } else {
      throw UnknownException();
    }
  }

  Exception _transformDioExceptionToCustom(DioException error) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.connectionError ||
        error.error is SocketException) {
      return ConnectionException();
    }

    if (error.type == DioExceptionType.cancel) {
      return CancelException();
    }

    if (error.response != null) {
      final statusCode = error.response!.statusCode;
      final responseData = error.response!.data;

      if (statusCode != null && statusCode >= 400 && statusCode < 500) {
        return ClientErrorException(error: responseData);
      } else if (statusCode != null && statusCode >= 500 && statusCode < 600) {
        return ServerErrorException(error: responseData);
      }
    }

    return UnknownException();
  }

  Dio get dio => _dio;
}

class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final transformedError = _transformError(err);
    
    handler.reject(transformedError);
  }

  DioException _transformError(DioException originalError) {
    if (originalError.type == DioExceptionType.connectionTimeout ||
        originalError.type == DioExceptionType.receiveTimeout ||
        originalError.type == DioExceptionType.sendTimeout ||
        originalError.type == DioExceptionType.connectionError ||
        originalError.error is SocketException) {
      return DioException(
        requestOptions: originalError.requestOptions,
        error: ConnectionException(),
        type: originalError.type,
      );
    }

    if (originalError.type == DioExceptionType.cancel) {
      return DioException(
        requestOptions: originalError.requestOptions,
        error: CancelException(),
        type: originalError.type,
      );
    }

    if (originalError.response != null) {
      final statusCode = originalError.response!.statusCode;
      final responseData = originalError.response!.data;

      if (statusCode != null && statusCode >= 400 && statusCode < 500) {
        log('Client error $statusCode: ${responseData.toString()}');
        return DioException(
          requestOptions: originalError.requestOptions,
          response: originalError.response,
          error: ClientErrorException(error: responseData),
          type: originalError.type,
        );
      }
      
      if (statusCode != null && statusCode >= 500 && statusCode < 600) {
        log('Server error $statusCode: ${responseData.toString()}');
        return DioException(
          requestOptions: originalError.requestOptions,
          response: originalError.response,
          error: ServerErrorException(error: responseData),
          type: originalError.type,
        );
      }
    }

    return DioException(
      requestOptions: originalError.requestOptions,
      error: UnknownException(),
      type: originalError.type,
    );
  }
}

class CancelException implements Exception {
  @override
  String toString() => 'Request cancelled';
}