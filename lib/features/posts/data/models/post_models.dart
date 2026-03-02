import '../../domain/entities/post_entities.dart';

/// Data model for Post — handles JSON serialization.
class PostModel extends PostEntity {
  const PostModel({
    required super.userId,
    required super.id,
    required super.title,
    required super.body,
  });

  /// Creates PostModel from JSON map with null-safety and type checking
  factory PostModel.fromJson(Map<String, dynamic> json) {
    return PostModel(
      userId: json['userId'] as int? ?? 0,
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
    );
  }

  /// Creates PostModel from PostEntity (useful for conversion)
  factory PostModel.fromEntity(PostEntity entity) {
    return PostModel(
      userId: entity.userId,
      id: entity.id,
      title: entity.title,
      body: entity.body,
    );
  }

  /// Produces JSON for API requests
  /// 
  /// For POST: Excludes 'id' (server-generated)
  /// For PUT: Includes all fields
  Map<String, dynamic> toJson({bool includeId = false}) {
    final data = <String, dynamic>{
      'title': title,
      'body': body,
      'userId': userId,
    };
    
    if (includeId) {
      data['id'] = id;
    }
    
    return data;
  }

  /// Produces JSON for POST request (excludes id)
  Map<String, dynamic> toCreateJson() => toJson(includeId: false);

  /// Produces JSON for PUT request (includes id)
  Map<String, dynamic> toUpdateJson() => toJson(includeId: true);

  /// Creates a copy with modified fields
  PostModel copyWith({
    int? userId,
    int? id,
    String? title,
    String? body,
  }) {
    return PostModel(
      userId: userId ?? this.userId,
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
    );
  }

  /// Converts model back to entity
  PostEntity toEntity() {
    return PostEntity(
      userId: userId,
      id: id,
      title: title,
      body: body,
    );
  }

  @override
  String toString() {
    return 'PostModel(userId: $userId, id: $id, title: $title, body: $body)';
  }
}