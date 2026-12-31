import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:exposurex_flutter/models/post.dart';
import 'package:exposurex_flutter/models/profile.dart';
import 'package:exposurex_flutter/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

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

  test('sanitizeAvatarUrl strips fake pravatar placeholders and keeps valid URLs', () {
    expect(sanitizeAvatarUrl('https://i.pravatar.cc/150?u=danny'), '');
    expect(sanitizeAvatarUrl('  '), '');
    expect(
      sanitizeAvatarUrl('https://acqrgttjjotjusjbnbik.supabase.co/storage/v1/object/public/avatars/u1/a.jpg'),
      'https://acqrgttjjotjusjbnbik.supabase.co/storage/v1/object/public/avatars/u1/a.jpg',
    );
  });

  test('AppTheme supports both Monochrome and original #6750A4 Colorful palettes', () {
    final mono = AppTheme.light(palette: AppPalette.monochrome);
    final colorful = AppTheme.light(palette: AppPalette.colorful);

    expect(mono.colorScheme.primary, AppColors.lightInk);
    expect(colorful.colorScheme.surface, const Color(0xFFF4EFFA));
    expect(colorful.colorScheme.primary, isNot(AppColors.lightInk));
  });
}
