import 'package:dio/dio.dart';

import '../../../core/config/api_endpoints.dart';
import '../../../core/events/data_changes.dart';
import '../../../core/network/api_client.dart';
import '../domain/forum_repository.dart';
import '../domain/post.dart';

class ForumRepositoryImpl implements ForumRepository {
  ForumRepositoryImpl(this._dio, [this._changes]);

  final Dio _dio;
  final DataChanges? _changes;

  /// Responde un `Page` de Spring (`{ content: [...] }`).
  @override
  Future<List<Post>> getPosts(int buildingId) => guardApiCall(() async {
        final response = await _dio.get<Object>(
          ApiEndpoints.posts,
          queryParameters: {'buildingId': buildingId, 'page': 0, 'size': 50},
        );
        return parseList(response.data, Post.fromJson);
      });

  @override
  Future<Post> createPost({required String title, required String content}) => guardApiCall(() async {
        final response = await _dio.post<Map<String, dynamic>>(
          ApiEndpoints.posts,
          data: {'title': title, 'content': content},
        );
        _changes?.notify();
        return Post.fromJson(response.data!);
      });
}
