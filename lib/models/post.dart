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
    final ratio = 1.0 + (hash % 8) * 0.15;
    return Post(
      id: json['id'],
      imageUrl: json['image_url'] ?? '',
      caption: json['caption'] ?? '',
      username: json['username'] ?? 'anonymous',
      avatarUrl: 'https://i.pravatar.cc/150?u=${json['username']}',
      upvotes: json['upvotes'] ?? 0,
      commentCount: commentCount,
      createdAt: DateTime.parse(json['created_at']),
      aspectRatio: ratio,
    );
  }

  Post copyWith({int? upvotes}) => Post(
        id: id,
        imageUrl: imageUrl,
        caption: caption,
        username: username,
        avatarUrl: avatarUrl,
        upvotes: upvotes ?? this.upvotes,
        commentCount: commentCount,
        createdAt: createdAt,
        aspectRatio: aspectRatio,
      );
}
