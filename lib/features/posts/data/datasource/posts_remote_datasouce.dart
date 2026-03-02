import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../models/post_models.dart';

/// Abstract remote data source for Post operations
abstract class PostRemoteDataSource {
  /// Get all posts
  Future<List<PostModel>> getPosts();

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
  Future<List<PostModel>> getPosts() async {
    try {
      final response = await _apiClient.get(ApiEndpoints.posts);
      // JSONPlaceholder returns direct List
      final list = response.data as List<dynamic>;
      return list
          .map((e) => PostModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _handleException(e);
    }
  }

  @override
  Future<PostModel> getPost(int id) async {
    try {
      final response = await _apiClient.get(ApiEndpoints.postDetail(id));
      final data = response.data as Map<String, dynamic>;
      return PostModel.fromJson(data);
    } on DioException catch (e) {
      throw _handleException(e);
    }
  }

  @override
  Future<PostModel> createPost(Map<String, dynamic> data) async {
    try {
      final response = await _apiClient.post(ApiEndpoints.posts, data: data);
      final res = response.data as Map<String, dynamic>;
      return PostModel.fromJson(res);
    } on DioException catch (e) {
      throw _handleException(e);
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
      throw _handleException(e);
    }
  }

  @override
  Future<void> deletePost(int id) async {
    try {
      await _apiClient.delete(ApiEndpoints.postDetail(id));
      return;
    } on DioException catch (e) {
      throw _handleException(e);
    }
  }

  /// Centralized exception handling
  Exception _handleException(DioException e) {
    if (e.error is Exception) {
      return e.error as Exception;
    }
    return e;
  }
}