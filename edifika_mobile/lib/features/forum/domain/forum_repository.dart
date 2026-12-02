import 'post.dart';

abstract class ForumRepository {
  /// Muro del edificio (`GET /posts?buildingId=`).
  Future<List<Post>> getPosts(int buildingId);

  /// El residente publica en su edificio (el backend lo toma del token).
  Future<Post> createPost({required String title, required String content});
}
