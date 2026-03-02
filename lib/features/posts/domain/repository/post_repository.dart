import 'package:bloc_architecture/core/error/failures.dart';
import 'package:bloc_architecture/features/posts/domain/entities/post_entities.dart';
import 'package:dartz/dartz.dart';

// abstract class PostRepository {
//   Future<Either<Failure, List<PostEntity>>> getPosts();
// }

/// Abstract repository for Post CRUD operations with Either pattern
abstract class PostRepository {
  /// Get all posts
  /// 
  /// Optional [queryParams] for filtering (e.g., {'userId': 1})
  /// Returns [Right] with List<PostEntity> on success, [Left] with Failure on error
  Future<Either<Failure, List<PostEntity>>> getPosts({Map<String, dynamic>? queryParams});

  /// Get single post by ID
  /// 
  /// [id] - Post ID
  /// Returns [Right] with PostEntity on success, [Left] with Failure on error
  Future<Either<Failure, PostEntity>> getPost(int id);

  /// Create new post
  /// 
  /// [data] - Map containing post data:
  ///   - 'title': String (required)
  ///   - 'body': String (required)
  ///   - 'userId': int (required)
  /// Returns [Right] with created PostEntity on success, [Left] with Failure on error
  Future<Either<Failure, PostEntity>> createPost(Map<String, dynamic> data);

  /// Update existing post (PUT - full update)
  /// 
  /// [id] - Post ID to update
  /// [data] - Map containing complete post data:
  ///   - 'id': int (required)
  ///   - 'title': String (required)
  ///   - 'body': String (required)
  ///   - 'userId': int (required)
  /// Returns [Right] with updated PostEntity on success, [Left] with Failure on error
  Future<Either<Failure, PostEntity>> updatePost(int id, Map<String, dynamic> data);

  /// Patch existing post (PATCH - partial update)
  /// 
  /// [id] - Post ID to patch
  /// [data] - Map containing fields to update (any combination):
  ///   - 'title': String? (optional)
  ///   - 'body': String? (optional)
  ///   - 'userId': int? (optional)
  /// Returns [Right] with patched PostEntity on success, [Left] with Failure on error
  Future<Either<Failure, PostEntity>> patchPost(int id, Map<String, dynamic> data);

  /// Delete post by ID
  /// 
  /// [id] - Post ID to delete
  /// Returns [Right] with true on success, [Left] with Failure on error
  Future<Either<Failure, bool>> deletePost(int id);
}