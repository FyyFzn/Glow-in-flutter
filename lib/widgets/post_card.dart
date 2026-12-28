import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../models/post.dart';

class PostCard extends StatelessWidget {
  const PostCard({required this.post, required this.onTap, super.key});

  final PostItem post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final imageUrl = _imageUrl(post.imageUrl);
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFEFE8E2)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: const Color(0xFFFFEFE3),
                    foregroundColor: const Color(0xFFFF6B00),
                    child: Text(_initial(post.authorName)),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(post.authorName, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(
                          '@${post.username.isEmpty ? 'glowin' : post.username}',
                          style: const TextStyle(color: Color(0xFF8A817B), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  if (post.categoryName.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        post.categoryName,
                        style: const TextStyle(
                          color: Color(0xFFB64D00),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(post.content, style: const TextStyle(fontSize: 15, height: 1.45)),
              if (imageUrl != null) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    imageUrl,
                    width: double.infinity,
                    height: 220,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      height: 160,
                      color: const Color(0xFFF5F0EB),
                      alignment: Alignment.center,
                      child: const Icon(Icons.image_not_supported_outlined, color: Color(0xFF9A8D83)),
                    ),
                  ),
                ),
              ],
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Divider(height: 1, color: Color(0xFFF0EBE6)),
              ),
              Row(
                children: [
                  const Icon(Icons.favorite_border, size: 19, color: Color(0xFF8A817B)),
                  const SizedBox(width: 6),
                  Text('${post.likesCount}', style: const TextStyle(color: Color(0xFF766E68))),
                  const SizedBox(width: 20),
                  const Icon(Icons.chat_bubble_outline, size: 18, color: Color(0xFF8A817B)),
                  const SizedBox(width: 6),
                  Text('${post.commentsCount}', style: const TextStyle(color: Color(0xFF766E68))),
                  const Spacer(),
                  const Text('Baca selengkapnya', style: TextStyle(color: Color(0xFFFF6B00), fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _initial(String name) {
    final value = name.trim();
    return value.isEmpty ? 'G' : value.substring(0, 1).toUpperCase();
  }

  String? _imageUrl(String? value) {
    if (value == null || value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri != null && uri.hasScheme) return value;
    final base = Uri.tryParse(AppConfig.apiBaseUrl);
    if (base == null || base.host.isEmpty) return null;
    final path = value.startsWith('/') ? value : '/$value';
    return base.replace(path: '${base.path}$path').toString();
  }
}