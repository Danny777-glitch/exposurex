class Post {
  final String id;
  final String imageUrl;
  final String caption;
  final String username;
  final String avatarUrl;
  final int upvotes;
  final int commentCount;
  final DateTime createdAt;
  final double aspectRatio;

  const Post({
    required this.id,
    required this.imageUrl,
    required this.caption,
    required this.username,
    required this.avatarUrl,
    required this.upvotes,
    required this.commentCount,
    required this.createdAt,
    required this.aspectRatio,
  });

  factory Post.fromJson(Map<String, dynamic> json, {int commentCount = 0}) {
    final hash = json['id'].toString().codeUnits.fold(0, (a, b) => a + b);
    final ratio = 0.85 + (hash % 6) * 0.12;

    String authorUsername = json['username']?.toString() ?? '';
    String authorAvatarUrl = json['avatar_url']?.toString() ?? '';

    if (json['profiles'] != null && json['profiles'] is Map) {
      final prof = json['profiles'] as Map<String, dynamic>;
      if (prof['username'] != null && prof['username'].toString().trim().isNotEmpty) {
        authorUsername = prof['username'].toString();
      }
      if (prof['avatar_url'] != null && prof['avatar_url'].toString().trim().isNotEmpty) {
        authorAvatarUrl = prof['avatar_url'].toString();
      }
    }

    if (authorUsername.trim().isEmpty) {
      authorUsername = 'Creator';
    }

    return Post(
      id: json['id'].toString(),
      imageUrl: json['image_url']?.toString() ?? '',
      caption: json['caption']?.toString() ?? '',
      username: authorUsername,
      avatarUrl: authorAvatarUrl,
      upvotes: (json['upvotes'] as num?)?.toInt() ?? 0,
      commentCount: commentCount,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      aspectRatio: ratio,
    );
  }

  Post copyWith({
    String? id,
    String? imageUrl,
    String? caption,
    String? username,
    String? avatarUrl,
    int? upvotes,
    int? commentCount,
    DateTime? createdAt,
    double? aspectRatio,
  }) {
    return Post(
      id: id ?? this.id,
      imageUrl: imageUrl ?? this.imageUrl,
      caption: caption ?? this.caption,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      upvotes: upvotes ?? this.upvotes,
      commentCount: commentCount ?? this.commentCount,
      createdAt: createdAt ?? this.createdAt,
      aspectRatio: aspectRatio ?? this.aspectRatio,
    );
  }
}
