import '../models/category.dart';
import '../models/message.dart';
import '../models/post.dart';
import 'api_client.dart';

class GlowinApi {
  const GlowinApi(this._client);

  final ApiClient _client;

  Future<PostPage> getPosts({int page = 1}) async {
    final response = await _client.get(
      '/api/posts',
      query: {'page': '$page'},
    );
    return PostPage.fromApi(response);
  }

  Future<PostItem> getPost(int id) async {
    final response = await _client.get('/api/posts/$id');
    final data = response is Map ? response['data'] : response;
    if (data is! Map) throw const ApiException('Data postingan tidak valid.');
    return PostItem.fromJson(Map<String, dynamic>.from(data));
  }

  Future<void> createPost({
    required String content,
    int? categoryId,
    String? image,
    bool isAnonymous = false,
  }) async {
    await _client.post(
      '/api/posts',
      body: {
        'content': content,
        'category_id': categoryId,
        'image': image,
        'is_anonymous': isAnonymous,
      },
    );
  }

  Future<void> updatePost({
    required int id,
    required String content,
    int? categoryId,
    String? image,
    bool isAnonymous = false,
  }) async {
    await _client.put(
      '/api/posts/$id',
      body: {
        'content': content,
        'category_id': categoryId,
        'image': image,
        'is_anonymous': isAnonymous,
      },
    );
  }

  Future<void> deletePost(int id) async {
    await _client.delete('/api/posts/$id');
  }

  Future<List<Map<String, dynamic>>> getComments(int postId) async {
    final response = await _client.get('/api/posts/$postId/comments');
    final payload = response is Map ? response['data'] : response;
    final records = payload is Map ? payload['data'] : payload;
    if (records is! List) return [];
    return records.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<void> createComment({required int postId, required String text}) async {
    await _client.post('/api/posts/$postId/comments', body: {'post_id': postId, 'comment_text': text});
  }

  Future<void> likePost(int id) async { await _client.post('/api/posts/$id/like'); }
  Future<void> unlikePost(int id) async { await _client.delete('/api/posts/$id/like'); }
  Future<void> updateProfile(Map<String, dynamic> fields) async { await _client.put('/api/profile', body: fields); }
  Future<void> followUser(int id) async { await _client.post('/api/users/$id/follow'); }
  Future<void> unfollowUser(int id) async { await _client.delete('/api/users/$id/follow'); }
  Future<Object?> getNotifications() => _client.get('/api/notifications');
  Future<void> markAllNotificationsRead() async { await _client.put('/api/notifications/read'); }

  Future<List<GlowinCategory>> getCategories() async {
    final response = await _client.get('/api/categories');
    final records = response is Map ? response['data'] : response;
    if (records is! List) return [];
    return records
        .whereType<Map>()
        .map((item) => GlowinCategory.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> createCategory({required String name, String? description}) async {
    await _client.post(
      '/api/categories',
      body: {'name': name, 'description': description},
    );
  }

  Future<void> updateCategory({
    required int id,
    required String name,
    String? description,
  }) async {
    await _client.put(
      '/api/categories/$id',
      body: {'name': name, 'description': description},
    );
  }

  Future<void> deleteCategory(int id) async {
    await _client.delete('/api/categories/$id');
  }

  Future<List<Map<String, dynamic>>> getChatUsers() async {
    final response = await _client.get('/api/chat-users');
    final records = response is Map ? response['data'] : response;
    if (records is! List) return [];
    return records.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<List<GlowinMessage>> getMessages({required int userId}) async {
    final response = await _client.get(
      '/api/messages',
      query: {'user_id': '$userId'},
    );
    final records = response is Map ? response['data'] : response;
    if (records is! List) return [];
    return records
        .whereType<Map>()
        .map((item) => GlowinMessage.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> createMessage({
    required int receiverId,
    required String message,
  }) async {
    await _client.post(
      '/api/messages',
      body: {'receiver_id': receiverId, 'message': message},
    );
  }

  Future<void> updateMessage({required int id, required String message}) async {
    await _client.put('/api/messages/$id', body: {'message': message});
  }

  Future<void> deleteMessage(int id) async {
    await _client.delete('/api/messages/$id');
  }
}