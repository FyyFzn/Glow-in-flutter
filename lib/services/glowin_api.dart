import '../models/category.dart';
import '../models/message.dart';
import '../models/post.dart';
import '../models/user_profile.dart';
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

  /// Lists the comments of [postId].
  ///
  /// Laravel's `CommentController@index` filters on the `post_id` query
  /// parameter and ignores the `{post}` URL parameter, so the query parameter
  /// is required to get only this post's comments.
  Future<List<Map<String, dynamic>>> getComments(int postId) async {
    final response = await _client.get(
      '/api/posts/$postId/comments',
      query: {'post_id': '$postId'},
    );
    final payload = response is Map ? response['data'] : response;
    final records = payload is Map ? payload['data'] : payload;
    if (records is! List) return [];
    return records.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<void> createComment({required int postId, required String text}) async {
    await _client.post('/api/posts/$postId/comments', body: {'post_id': postId, 'comment_text': text});
  }

  Future<void> deleteComment(int commentId) async {
    await _client.delete('/api/mobile/comments/$commentId');
  }

  /// Updates a comment through the mobile endpoint (Laravel allows the author
  /// or an admin).
  Future<void> updateComment({required int commentId, required String text}) async {
    await _client.put(
      '/api/mobile/comments/$commentId',
      body: {'comment_text': text},
    );
  }

  Future<Map<String, dynamic>> likePost(int id, {String type = 'like'}) async {
    final response = await _client.post('/api/posts/$id/like', body: {'type': type});
    return response is Map ? Map<String, dynamic>.from(response) : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> unlikePost(int id) async {
    final response = await _client.delete('/api/posts/$id/like');
    return response is Map ? Map<String, dynamic>.from(response) : <String, dynamic>{};
  }

  Future<GlowinUser> getProfile() async {
    final response = await _client.get('/api/profile');
    if (response is! Map) throw const ApiException('Profil tidak valid.');
    return GlowinUser.fromJson(Map<String, dynamic>.from(response));
  }

  Future<GlowinUser> updateProfile(Map<String, dynamic> fields) async {
    final response = await _client.put('/api/profile', body: fields);
    if (response is! Map) throw const ApiException('Profil tidak valid.');
    return GlowinUser.fromJson(Map<String, dynamic>.from(response));
  }

  Future<GlowinUser> uploadAvatar(String filePath) async {
    final response = await _client.postMultipart(
      '/api/profile/avatar',
      fileField: 'avatar',
      filePath: filePath,
    );
    final data = response is Map ? response['data'] : response;
    if (data is! Map) throw const ApiException('Avatar tidak valid.');
    return GlowinUser.fromJson(Map<String, dynamic>.from(data));
  }

  Future<GlowinUser> deleteAvatar() async {
    final response = await _client.delete('/api/profile/avatar');
    final data = response is Map ? response['data'] : null;
    if (data is Map) return GlowinUser.fromJson(Map<String, dynamic>.from(data));
    return getProfile();
  }

  Future<void> followUser(int id) async {
    await _client.post('/api/users/$id/follow');
  }

  Future<void> unfollowUser(int id) async {
    await _client.delete('/api/users/$id/follow');
  }

  Future<Map<String, dynamic>> getFollowStatus(int id) async {
    final response = await _client.get('/api/users/$id/follow/status');
    if (response is Map && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data']);
    }
    if (response is Map) return Map<String, dynamic>.from(response);
    return <String, dynamic>{};
  }

  /// Deletes the signed-in account. Laravel requires the current password.
  Future<void> deleteAccount({required String password}) {
    return _client.delete('/api/profile', body: {'password': password});
  }

  /// Followers of the signed-in account: `{followers: [...], counts: {...}}`.
  Future<Map<String, dynamic>> getFollowers() async {
    final response = await _client.get('/api/profile/followers');
    return _dataMap(response, const {'followers': <Map<String, dynamic>>[]});
  }

  /// Accounts followed by the signed-in account: `{following: [...], counts}`.
  Future<Map<String, dynamic>> getFollowing() async {
    final response = await _client.get('/api/profile/following');
    return _dataMap(response, const {'following': <Map<String, dynamic>>[]});
  }

  /// Removes [userId] from the signed-in account's followers.
  Future<void> removeFollower(int userId) async {
    await _client.delete('/api/users/$userId/follower');
  }

  /// CRUD relasi pengikut (`/api/followers`).
  Future<Map<String, dynamic>> getFollowerRelations() async {
    final response = await _client.get('/api/followers');
    return _dataMap(response, const {'followers': <Map<String, dynamic>>[]});
  }

  Future<Map<String, dynamic>> getFollowerRelation(int id) async {
    final response = await _client.get('/api/followers/$id');
    final data = response is Map ? response['data'] : null;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const ApiException('Data relasi pengikut tidak valid.');
  }

  Future<void> createFollowerRelation({required int followerId}) async {
    await _client.post('/api/followers', body: {'follower_id': followerId});
  }

  Future<void> updateFollowerRelation({required int id, required int followerId}) async {
    await _client.put('/api/followers/$id', body: {'follower_id': followerId});
  }

  Future<void> deleteFollowerRelation(int id) async {
    await _client.delete('/api/followers/$id');
  }

  /// CRUD relasi mengikuti (`/api/following`).
  Future<Map<String, dynamic>> getFollowingRelations() async {
    final response = await _client.get('/api/following');
    return _dataMap(response, const {'following': <Map<String, dynamic>>[]});
  }

  Future<Map<String, dynamic>> getFollowingRelation(int id) async {
    final response = await _client.get('/api/following/$id');
    final data = response is Map ? response['data'] : null;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const ApiException('Data relasi mengikuti tidak valid.');
  }

  Future<void> createFollowingRelation({required int followingId}) async {
    await _client.post('/api/following', body: {'following_id': followingId});
  }

  Future<void> updateFollowingRelation({required int id, required int followingId}) async {
    await _client.put('/api/following/$id', body: {'following_id': followingId});
  }

  Future<void> deleteFollowingRelation(int id) async {
    await _client.delete('/api/following/$id');
  }

  /// Public profile of another account, by username.
  Future<GlowinUser> getUserProfile(String username) async {
    final response = await _client.get('/api/users/$username');
    if (response is! Map) throw const ApiException('Profil pengguna tidak valid.');
    return GlowinUser.fromJson(Map<String, dynamic>.from(response));
  }

  Future<List<Map<String, dynamic>>> getNotifications() async {
    final response = await _client.get('/api/mobile/notifications');
    if (response is List) return response.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    if (response is Map && response['data'] is List) {
      return (response['data'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [];
  }

  Future<int> getUnreadNotificationCount() async {
    final response = await _client.get('/api/mobile/notifications/realtime');
    if (response is Map) {
      return _asInt(response['unread_count']);
    }
    return 0;
  }

  Future<void> markNotificationRead(int id) async {
    await _client.put('/api/mobile/notifications/$id/read');
  }

  Future<void> markAllNotificationsRead() async {
    await _client.put('/api/mobile/notifications/read');
  }

  Future<void> deleteNotification(int id) async {
    await _client.delete('/api/mobile/notifications/$id');
  }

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
    final response = await _client.get('/api/mobile/chat/contacts');
    final records = response is Map ? response['data'] : response;
    if (records is! List) return [];
    return records.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  /// Detail satu pesan (`GET /api/messages/{id}`).
  Future<GlowinMessage> getMessage(int id) async {
    final response = await _client.get('/api/messages/$id');
    final data = response is Map ? response['data'] : response;
    if (data is! Map) throw const ApiException('Data pesan tidak valid.');
    return GlowinMessage.fromJson(Map<String, dynamic>.from(data));
  }

  Future<List<GlowinMessage>> getMessages({required int userId}) async {
    final response = await _client.get(
      '/api/mobile/chat/messages',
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
      '/api/mobile/chat/messages',
      body: {'receiver_id': receiverId, 'message': message},
    );
  }

  Future<void> updateMessage({required int id, required String message}) async {
    await _client.put('/api/messages/$id', body: {'message': message});
  }

  Future<void> deleteMessage(int id) async {
    await _client.delete('/api/messages/$id');
  }

  // Schedule/Booking (Jaki API) - only create/update/delete are available.
  Future<Map<String, dynamic>> createSchedule({
    required String availableDate,
    required String startTime,
    required String endTime,
    int? priceAmount,
  }) async {
    final body = <String, dynamic>{
      'available_date': availableDate,
      'start_time': startTime,
      'end_time': endTime,
    };
    if (priceAmount != null) body['price_amount'] = priceAmount;
    final response = await _client.post('/api/schedules', body: body);
    return response is Map ? Map<String, dynamic>.from(response) : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> updateSchedule({
    required int id,
    String? availableDate,
    String? startTime,
    String? endTime,
    int? priceAmount,
    String? status,
  }) async {
    final body = <String, dynamic>{};
    if (availableDate != null) body['available_date'] = availableDate;
    if (startTime != null) body['start_time'] = startTime;
    if (endTime != null) body['end_time'] = endTime;
    if (priceAmount != null) body['price_amount'] = priceAmount;
    if (status != null) body['status'] = status;
    final response = await _client.put('/api/schedules/$id', body: body);
    return response is Map ? Map<String, dynamic>.from(response) : <String, dynamic>{};
  }

  Future<void> deleteSchedule(int id) async {
    await _client.delete('/api/schedules/$id');
  }

  Future<Map<String, dynamic>> createBooking({
    required int scheduleId,
    String? notes,
  }) async {
    final body = <String, dynamic>{'schedule_id': scheduleId};
    if (notes != null) body['notes'] = notes;
    final response = await _client.post('/api/bookings', body: body);
    return response is Map ? Map<String, dynamic>.from(response) : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> updateBooking({
    required int id,
    required String status,
  }) async {
    final response = await _client.put('/api/bookings/$id', body: {'status': status});
    return response is Map ? Map<String, dynamic>.from(response) : <String, dynamic>{};
  }

  Future<void> deleteBooking(int id) async {
    await _client.delete('/api/bookings/$id');
  }

  Map<String, dynamic> _dataMap(Object? response, Map<String, dynamic> fallback) {
    final data = response is Map ? response['data'] : null;
    return data is Map ? Map<String, dynamic>.from(data) : fallback;
  }

  Future<Map<String, dynamic>> getSpesialisDashboard() async {
    final response = await _client.get('/api/mobile/dashboard/spesialis');
    return response is Map ? Map<String, dynamic>.from(response['data'] as Map) : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getAdminDashboard() async {
    final response = await _client.get('/api/mobile/dashboard/admin');
    return response is Map ? Map<String, dynamic>.from(response['data'] as Map) : <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> getReports({String status = 'all'}) async {
    final response = await _client.get('/api/mobile/reports', query: {'status': status});
    final payload = response is Map ? response['data'] : response;
    if (payload is! List) return [];
    return payload.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<void> updateReportStatus(int id, String status) async {
    await _client.put('/api/mobile/reports/$id', body: {'status': status});
  }

  Future<void> deleteReport(int id) async {
    await _client.delete('/api/mobile/reports/$id');
  }

  Future<void> deleteReportedContent(int id) async {
    await _client.delete('/api/mobile/reports/$id/content');
  }

  Future<void> createReport({required String type, required int id, required String reason}) async {
    await _client.post('/api/mobile/reports', body: {
      'reported_type': type,
      'reported_id': id,
      'reason': reason,
    });
  }

  Future<void> updatePassword({required String currentPassword, required String password, required String confirmation}) async {
    await _client.put('/api/mobile/password', body: {
      'current_password': currentPassword,
      'password': password,
      'password_confirmation': confirmation,
    });
  }

  Future<List<Map<String, dynamic>>> getMobileSchedules() async {
    final response = await _client.get('/api/mobile/schedules');
    final payload = response is Map ? response['data'] : response;
    if (payload is! List) return [];
    return payload.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<List<Map<String, dynamic>>> getMobileBookings() async {
    final response = await _client.get('/api/mobile/bookings');
    final payload = response is Map ? response['data'] : response;
    if (payload is! List) return [];
    return payload.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<Map<String, dynamic>> getMobileSpecialists() async {
    final response = await _client.get('/api/mobile/specialists');
    return response is Map ? Map<String, dynamic>.from(response['data'] as Map) : <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> getLeaderboard() async {
    final response = await _client.get('/api/mobile/leaderboard');
    final payload = response is Map ? response['data'] : response;
    if (payload is! List) return [];
    return payload.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<List<String>> getImages() async {
    final response = await _client.get('/api/mobile/images');
    if (response is List) return response.map((e) => e.toString()).toList();
    return [];
  }

  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    final response = await _client.get('/api/mobile/users', query: {'search': query});
    if (response is List) return response.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
    return [];
  }

}

int _asInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}