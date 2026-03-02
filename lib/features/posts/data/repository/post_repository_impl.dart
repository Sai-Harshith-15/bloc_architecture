// lib/features/posts/data/repository/post_repository_impl.dart

import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/post_entities.dart';
import '../../domain/repository/post_repository.dart';
import '../datasource/posts_remote_datasouce.dart';

class PostRepositoryImpl implements PostRepository {
  final PostRemoteDataSource _remote;
  final NetworkInfo _network;

  PostRepositoryImpl({
    required PostRemoteDataSource remoteDataSource,
    required NetworkInfo network,
  }) : _remote = remoteDataSource,
       _network = network;

  @override
  Future<Either<Failure, List<PostEntity>>> getPosts({
    Map<String, dynamic>? queryParams,
  }) async {
    // 🌐 Step 1: Check network connection
    if (!await _network.isConnected) {
      return const Left(NetworkFailure(message: 'No internet connection.'));
    }

    try {
      // 🚀 Step 2: Call remote data source
      final result = await _remote.getPosts(queryParams: queryParams);
      return Right(result);
    } on ServerException catch (e) {
      // ❌ Step 3: Handle server errors with detailed logging
      debugPrint(
        '❌ [PostRepo] getPosts: ${e.message} (Code: ${e.code}, Status: ${e.statusCode})',
      );
      return Left(
        ServerFailure(
          message: e.message,
          code: e.code,
          statusCode: e.statusCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, PostEntity>> getPost(int id) async {
    if (!await _network.isConnected) {
      return const Left(NetworkFailure(message: 'No internet connection.'));
    }

    try {
      final result = await _remote.getPost(id);
      return Right(result);
    } on ServerException catch (e) {
      debugPrint('❌ [PostRepo] getPost($id): ${e.message}');
      return Left(
        ServerFailure(
          message: e.message,
          code: e.code,
          statusCode: e.statusCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, PostEntity>> createPost(
    Map<String, dynamic> data,
  ) async {
    if (!await _network.isConnected) {
      return const Left(NetworkFailure(message: 'No internet connection.'));
    }

    try {
      final result = await _remote.createPost(data);
      return Right(result);
    } on ServerException catch (e) {
      debugPrint('❌ [PostRepo] createPost: ${e.message}');
      return Left(
        ServerFailure(
          message: e.message,
          code: e.code,
          statusCode: e.statusCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, PostEntity>> updatePost(
    int id,
    Map<String, dynamic> data,
  ) async {
    if (!await _network.isConnected) {
      return const Left(NetworkFailure(message: 'No internet connection.'));
    }

    try {
      final result = await _remote.updatePost(id, data);
      return Right(result);
    } on ServerException catch (e) {
      debugPrint('❌ [PostRepo] updatePost($id): ${e.message}');
      return Left(
        ServerFailure(
          message: e.message,
          code: e.code,
          statusCode: e.statusCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, PostEntity>> patchPost(
    int id,
    Map<String, dynamic> data,
  ) async {
    if (!await _network.isConnected) {
      return const Left(NetworkFailure(message: 'No internet connection.'));
    }

    try {
      // Note: JSONPlaceholder doesn't support PATCH, so we simulate with PUT
      // In real API, create a separate patchPost method in DataSource
      final result = await _remote.updatePost(id, data);
      return Right(result);
    } on ServerException catch (e) {
      debugPrint('❌ [PostRepo] patchPost($id): ${e.message}');
      return Left(
        ServerFailure(
          message: e.message,
          code: e.code,
          statusCode: e.statusCode,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, bool>> deletePost(int id) async {
    if (!await _network.isConnected) {
      return const Left(NetworkFailure(message: 'No internet connection.'));
    }

    try {
      await _remote.deletePost(id);
      return const Right(true); // Return true on successful deletion
    } on ServerException catch (e) {
      debugPrint('❌ [PostRepo] deletePost($id): ${e.message}');
      return Left(
        ServerFailure(
          message: e.message,
          code: e.code,
          statusCode: e.statusCode,
        ),
      );
    }
  }
}
