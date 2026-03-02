import 'package:dio/dio.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/post_models.dart';

/// Abstract remote data source for Post operations
abstract class PostRemoteDataSource {
  /// Get all posts
  Future<List<PostModel>> getPosts({Map<String, dynamic>? queryParams});

  /// Get single post by ID
  Future<PostModel> getPost(int id);

  /// Create new post
  Future<PostModel> createPost(Map<String, dynamic> data);

  /// Update existing post (PUT)
  Future<PostModel> updatePost(int id, Map<String, dynamic> data);

  /// Delete post by ID
  Future<void> deletePost(int id);
}

/// Implementation of PostRemoteDataSource using ApiClient
class PostRemoteDataSourceImpl implements PostRemoteDataSource {
  final ApiClient _apiClient;

  PostRemoteDataSourceImpl({required ApiClient apiClient})
    : _apiClient = apiClient;

  @override
  Future<List<PostModel>> getPosts({Map<String, dynamic>? queryParams}) async {
    try {
      final response = await _apiClient.get(ApiEndpoints.posts);
      // JSONPlaceholder returns direct List
      final list = response.data as List<dynamic>;
      return list
          .map((e) => PostModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  @override
  Future<PostModel> getPost(int id) async {
    try {
      final response = await _apiClient.get(ApiEndpoints.postDetail(id));
      final data = response.data as Map<String, dynamic>;
      return PostModel.fromJson(data);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  @override
  Future<PostModel> createPost(Map<String, dynamic> data) async {
    try {
      final response = await _apiClient.post(ApiEndpoints.posts, data: data);
      final res = response.data as Map<String, dynamic>;
      return PostModel.fromJson(res);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  @override
  Future<PostModel> updatePost(int id, Map<String, dynamic> data) async {
    try {
      final response = await _apiClient.put(
        ApiEndpoints.postDetail(id),
        data: data,
      );
      final res = response.data as Map<String, dynamic>;
      return PostModel.fromJson(res);
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  @override
  Future<void> deletePost(int id) async {
    try {
      await _apiClient.delete(ApiEndpoints.postDetail(id));
      return;
    } on DioException catch (e) {
      throw _handleDioException(e);
    }
  }

  /// 🎯 Convert DioException to ServerException with detailed info
  ServerException _handleDioException(DioException e) {
    String message = 'Something went wrong';
    String? code;
    int? statusCode = e.response?.statusCode;

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        message = 'Connection timeout. Please check your internet.';
        code = 'TIMEOUT';
        break;
      case DioExceptionType.badResponse:
        message =
            e.response?.data?['message'] ??
            'Server error: ${e.response?.statusCode}';
        code = 'HTTP_${e.response?.statusCode}';
        break;
      case DioExceptionType.connectionError:
        message = 'No internet connection';
        code = 'NO_CONNECTION';
        break;
      default:
        message = e.message ?? 'Unknown error occurred';
        code = 'UNKNOWN';
    }

    return ServerException(
      message: message,
      code: code,
      statusCode: statusCode,
    );
  }
}
