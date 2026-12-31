import 'package:flutter_test/flutter_test.dart';
import 'package:exposurex_flutter/models/post.dart';

void main() {
  test('Post.fromJson parses v2 fields and comment count', () {
    final post = Post.fromJson({
      'id': '123',
      'user_id': 'u1',
      'image_url': 'https://example.com/photo.jpg',
      'caption': 'Evening rain',
      'category': 'Street',
      'camera_meta': '35MM · f/2.0',
      'username': 'danny',
      'upvotes': 12,
      'comments': [
        {'count': 4}
      ],
      'created_at': '2026-12-31T10:00:00Z',
    });

    expect(post.id, '123');
    expect(post.category, 'Street');
    expect(post.cameraMeta, '35MM · f/2.0');
    expect(post.commentCount, 4);
    expect(post.upvotes, 12);
  });
}
