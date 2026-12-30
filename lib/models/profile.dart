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
      id: json['id'].toString(),
      username: json['username']?.toString() ?? '',
      avatarUrl: json['avatar_url']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
