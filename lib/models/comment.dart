class Comment {
  final String id;
  final String postId;
  final String? parentId;
  final String username;
  final String avatarUrl;
  final String content;
  final DateTime createdAt;
  final List<Comment> replies;

  Comment({
    required this.id,
    required this.postId,
    this.parentId,
    required this.username,
    required this.avatarUrl,
    required this.content,
    required this.createdAt,
    List<Comment>? replies,
  }) : replies = replies ?? [];

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      id: json['id'],
      postId: json['post_id'],
      parentId: json['parent_id'],
      username: json['username'] ?? 'anonymous',
      avatarUrl: json['avatar_url'] ?? 'https://i.pravatar.cc/150?img=1',
      content: json['content'] ?? '',
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  String get timeAgo {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

List<Comment> buildCommentTree(List<Comment> flat) {
  final map = <String, Comment>{};
  final roots = <Comment>[];
  final mutable = flat
      .map((c) => Comment(
            id: c.id,
            postId: c.postId,
            parentId: c.parentId,
            username: c.username,
            avatarUrl: c.avatarUrl,
            content: c.content,
            createdAt: c.createdAt,
          ))
      .toList();

  for (final c in mutable) {
    map[c.id] = c;
  }
  for (final c in mutable) {
    if (c.parentId != null && map.containsKey(c.parentId)) {
      map[c.parentId]!.replies.add(c);
    } else {
      roots.add(c);
    }
  }
  return roots;
}
