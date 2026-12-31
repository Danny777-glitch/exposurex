String sanitizeAvatarUrl(Object? raw) {
  final value = raw?.toString().trim() ?? '';
  if (value.isEmpty) return '';
  final lower = value.toLowerCase();
  if (lower.contains('pravatar.cc')) return '';
  if (!lower.startsWith('http://') && !lower.startsWith('https://')) {
    return '';
  }
  return value;
}

class Profile {
  final String id;
  final String username;
  final String avatarUrl;
  final String bio;
  final DateTime createdAt;

  const Profile({
    required this.id,
    required this.username,
    required this.avatarUrl,
    this.bio = '',
    required this.createdAt,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'].toString(),
      username: json['username']?.toString() ?? 'User',
      avatarUrl: sanitizeAvatarUrl(json['avatar_url']),
      bio: json['bio']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
