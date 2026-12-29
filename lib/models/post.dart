class PostItem {
  const PostItem({
    required this.id,
    required this.userId,
    required this.content,
    required this.authorName,
    required this.username,
    required this.categoryName,
    required this.categoryId,
    required this.imageUrl,
    required this.isAnonymous,
    required this.likesCount,
    required this.commentsCount,
    required this.createdAt,
    this.authorPicture,
  });

  final int id;

  /// Author account id as returned by the API. Used to show edit and delete
  /// only to the author; the server still decides what is allowed.
  final int? userId;
  final String content;
  final String authorName;
  final String username;
  final String categoryName;
  final int? categoryId;
  final String? imageUrl;
  final bool isAnonymous;
  final int likesCount;
  final int commentsCount;
  final String? createdAt;

  /// `user.profile_pic` dari relasi `user` yang di-eager-load Laravel.
  final String? authorPicture;

  factory PostItem.fromJson(Map<String, dynamic> json) {
    final user = _asMap(json['user']);
    final category = _asMap(json['category']);
    final anonymous = json['is_anonymous'] == true || user?['is_anonymous'] == true;
    final rawImage = json['image']?.toString().trim();

    return PostItem(
      id: _asInt(json['id']),
      userId: json['user_id'] == null ? null : _asInt(json['user_id']),
      content: json['content']?.toString() ?? '',
      authorName: anonymous
          ? 'Anonim'
          : (user?['name']?.toString().trim().isNotEmpty == true
              ? user!['name'].toString()
              : user?['username']?.toString() ?? 'Glowin user'),
      username: anonymous ? 'anonim' : user?['username']?.toString() ?? '',
      categoryName: category?['name']?.toString() ?? '',
      categoryId: json['category_id'] == null ? null : _asInt(json['category_id']),
      imageUrl: rawImage == null || rawImage.isEmpty ? null : rawImage,
      isAnonymous: anonymous,
      likesCount: _asInt(json['likes_count']),
      commentsCount: _asInt(json['comments_count']),
      createdAt: json['created_at']?.toString(),
      authorPicture: anonymous ? null : user?['profile_pic']?.toString(),
    );
  }
}

class PostPage {
  const PostPage({
    required this.posts,
    required this.currentPage,
    required this.lastPage,
  });

  final List<PostItem> posts;
  final int currentPage;
  final int lastPage;

  factory PostPage.fromApi(Object? response) {
    if (response is! Map) {
      return const PostPage(posts: [], currentPage: 1, lastPage: 1);
    }

    final root = Map<String, dynamic>.from(response);
    final payload = root['data'];
    final page = payload is Map ? Map<String, dynamic>.from(payload) : null;
    final records = page == null ? payload : page['data'];
    final posts = records is List
        ? records
            .whereType<Map>()
            .map((item) => PostItem.fromJson(Map<String, dynamic>.from(item)))
            .toList()
        : <PostItem>[];

    return PostPage(
      posts: posts,
      currentPage: _asInt(page?['current_page'], fallback: 1),
      lastPage: _asInt(page?['last_page'], fallback: 1),
    );
  }
}

Map<String, dynamic>? _asMap(Object? value) {
  return value is Map ? Map<String, dynamic>.from(value) : null;
}

int _asInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}