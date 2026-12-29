import 'post.dart';

class GlowinUser {
  const GlowinUser({
    required this.id,
    required this.username,
    required this.name,
    required this.role,
    this.bio,
    this.location,
    this.profilePic,
    this.headerPic,
    this.profilePos,
    this.headerPos,
    this.followersCount = 0,
    this.followingCount = 0,
    this.postsCount = 0,
    this.isAnonymous = false,
    this.posts = const [],
    this.createdAt,
  });

  final int id;
  final String username;
  final String name;
  final String role;
  final String? bio;
  final String? location;
  final String? profilePic;

  /// `header_pic` untuk sampul halaman profil (`profile/show.blade.php`).
  final String? headerPic;
  final String? profilePos;
  final String? headerPos;
  final int followersCount;
  final int followingCount;
  final int postsCount;
  final bool isAnonymous;

  /// Posts embedded in `GET /api/profile` and `GET /api/users/{username}`.
  final List<PostItem> posts;

  /// `created_at` akun, dipakai untuk teks `Joined <bulan tahun>`.
  final String? createdAt;

  /// Sama dengan `translatedFormat('F Y')` di `profile/show.blade.php`.
  String? get joinedLabel {
    final date = createdAt == null ? null : DateTime.tryParse(createdAt!);
    if (date == null) return null;
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  factory GlowinUser.fromJson(Map<String, dynamic> json) {
    final rawPosts = json['posts'];
    return GlowinUser(
      id: _asInt(json['id']),
      username: json['username']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      role: json['role']?.toString() ?? 'postinger',
      bio: json['bio']?.toString(),
      location: json['location']?.toString(),
      profilePic: json['profile_pic']?.toString(),
      headerPic: json['header_pic']?.toString(),
      profilePos: json['profile_pos']?.toString(),
      headerPos: json['header_pos']?.toString(),
      followersCount: _asInt(json['followers_count']),
      followingCount: _asInt(json['following_count']),
      postsCount: _asInt(json['posts_count']),
      isAnonymous: json['is_anonymous'] == true,
      createdAt: json['created_at']?.toString(),
      posts: rawPosts is List
          ? rawPosts
              .whereType<Map>()
              .map((item) => PostItem.fromJson(Map<String, dynamic>.from(item)))
              .toList()
          : const [],
    );
  }

  bool get isAdmin => role == 'admin';
  bool get isSpesialis => role == 'spesialis';
  bool get isPostinger => role == 'postinger';

  /// Same account with a different post list. `PUT /api/profile` returns the
  /// account without its posts, so the previously loaded list is kept.
  GlowinUser withPosts(List<PostItem> value) => GlowinUser(
        id: id,
        username: username,
        name: name,
        role: role,
        bio: bio,
        location: location,
        profilePic: profilePic,
        headerPic: headerPic,
        profilePos: profilePos,
        headerPos: headerPos,
        followersCount: followersCount,
        followingCount: followingCount,
        postsCount: postsCount,
        isAnonymous: isAnonymous,
        posts: value,
        createdAt: createdAt,
      );
}

int _asInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}