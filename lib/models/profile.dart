class Profile {
  final String id;
  final String username;
  final String avatarUrl;
  final DateTime createdAt;

  const Profile({
    required this.id,
    required this.username,
    required this.avatarUrl,
    required this.createdAt,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'],
      username: json['username'] ?? '',
      avatarUrl: json['avatar_url'] ?? 'https://i.pravatar.cc/150?img=1',
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}
