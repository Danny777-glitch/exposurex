import 'profile.dart';

class Post {
  final String id;
  final String? userId;
  final String imageUrl;
  final String caption;
  final String category;
  final String cameraMeta;
  final String username;
  final String avatarUrl;
  final int upvotes;
  final int commentCount;
  final DateTime createdAt;
  final double aspectRatio;

  const Post({
    required this.id,
    this.userId,
    required this.imageUrl,
    required this.caption,
    required this.category,
    required this.cameraMeta,
    required this.username,
    required this.avatarUrl,
    required this.upvotes,
    required this.commentCount,
    required this.createdAt,
    required this.aspectRatio,
  });

  static const categories = [
    'All',
    'Street',
    'Mono',
    'Nature',
    'Portrait',
    'Architecture',
  ];

  factory Post.fromJson(Map<String, dynamic> json) {
    final idStr = json['id'].toString();
    final hash = idStr.codeUnits.fold(0, (a, b) => a + b);
    final ratio = 0.78 + (hash % 5) * 0.13;

    String authorUsername = json['username']?.toString() ?? '';
    String authorAvatarUrl = sanitizeAvatarUrl(json['avatar_url']);

    if (json['profiles'] is Map<String, dynamic>) {
      final prof = json['profiles'] as Map<String, dynamic>;
      final pName = prof['username']?.toString().trim() ?? '';
      final pAvatar = sanitizeAvatarUrl(prof['avatar_url']);
      if (pName.isNotEmpty) authorUsername = pName;
      if (pAvatar.isNotEmpty) authorAvatarUrl = pAvatar;
    }

    if (authorUsername.trim().isEmpty) {
      authorUsername = 'Creator';
    }

    int parsedCommentCount = 0;
    final rawComments = json['comments'];
    if (rawComments is List && rawComments.isNotEmpty) {
      final first = rawComments.first;
      if (first is Map && first['count'] is num) {
        parsedCommentCount = (first['count'] as num).toInt();
      }
    } else if (json['comment_count'] is num) {
      parsedCommentCount = (json['comment_count'] as num).toInt();
    }

    final rawCategory = json['category']?.toString().trim() ?? '';

    return Post(
      id: idStr,
      userId: json['user_id']?.toString(),
      imageUrl: json['image_url']?.toString() ?? '',
      caption: json['caption']?.toString() ?? '',
      category: rawCategory.isNotEmpty ? rawCategory : 'Street',
      cameraMeta: json['camera_meta']?.toString().trim() ?? '',
      username: authorUsername,
      avatarUrl: authorAvatarUrl,
      upvotes: (json['upvotes'] as num?)?.toInt() ?? 0,
      commentCount: parsedCommentCount,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      aspectRatio: ratio,
    );
  }

  Post copyWith({
    String? id,
    String? userId,
    String? imageUrl,
    String? caption,
    String? category,
    String? cameraMeta,
    String? username,
    String? avatarUrl,
    int? upvotes,
    int? commentCount,
    DateTime? createdAt,
    double? aspectRatio,
  }) {
    return Post(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      imageUrl: imageUrl ?? this.imageUrl,
      caption: caption ?? this.caption,
      category: category ?? this.category,
      cameraMeta: cameraMeta ?? this.cameraMeta,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      upvotes: upvotes ?? this.upvotes,
      commentCount: commentCount ?? this.commentCount,
      createdAt: createdAt ?? this.createdAt,
      aspectRatio: aspectRatio ?? this.aspectRatio,
    );
  }
}
