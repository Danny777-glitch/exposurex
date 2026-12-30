import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';

import '../models/profile.dart';
import '../models/post.dart';
import '../providers/auth_provider.dart';
import '../providers/posts_provider.dart';
import '../widgets/photo_card.dart';
import '../widgets/user_avatar.dart';
import '../widgets/glass_container.dart';
import '../widgets/spring_press.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  final String username;
  const ProfileScreen({super.key, required this.username});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Profile? _profile;
  List<Post> _posts = [];
  bool _loading = true;
  bool _notFound = false;
  bool _updatingAvatar = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);
    try {
      final supabase = Supabase.instance.client;

      // Fetch profile
      final profileData = await supabase
          .from('profiles')
          .select()
          .eq('username', widget.username)
          .maybeSingle();

      if (profileData == null) {
        setState(() {
          _notFound = true;
          _loading = false;
        });
        return;
      }

      _profile = Profile.fromJson(profileData);

      // Fetch user's posts
      final postsData = await supabase
          .from('posts')
          .select('*, profiles:user_id(username, avatar_url)')
          .eq('username', widget.username)
          .order('created_at', ascending: false);

      final postsList = (postsData as List).map((j) => Post.fromJson(j)).toList();

      if (mounted) {
        setState(() {
          _posts = postsList;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickAndUpdateAvatar() async {
    final picker = ImagePicker();
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(ctx).colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Change Profile Picture',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(ctx).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Choose from Gallery'),
              onTap: () async {
                Navigator.pop(ctx);
                final picked = await picker.pickImage(
                  source: ImageSource.gallery,
                  imageQuality: 85,
                );
                if (picked != null) _uploadAvatar(File(picked.path));
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: const Text('Take a Photo'),
              onTap: () async {
                Navigator.pop(ctx);
                final picked = await picker.pickImage(
                  source: ImageSource.camera,
                  imageQuality: 85,
                );
                if (picked != null) _uploadAvatar(File(picked.path));
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _uploadAvatar(File file) async {
    setState(() => _updatingAvatar = true);
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final ext = file.path.split('.').last;
      final fileName = '${user.id}_${DateTime.now().millisecondsSinceEpoch}.$ext';

      // 1. Upload to avatars bucket
      try {
        await supabase.storage.from('avatars').upload(
              fileName,
              file,
              fileOptions: const FileOptions(upsert: true),
            );
      } catch (e) {
        debugPrint('Avatar storage upload warning: $e');
      }

      final avatarUrl = supabase.storage.from('avatars').getPublicUrl(fileName);

      // 2. Update profiles table
      await supabase.from('profiles').update({
        'avatar_url': avatarUrl,
      }).eq('id', user.id);

      // 3. Refresh Riverpod providers
      ref.invalidate(currentProfileProvider);
      ref.invalidate(postsProvider);

      await _loadProfile();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile picture updated! 📸')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update avatar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingAvatar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final currentUser = ref.watch(currentUserProvider);
    final currentProfileAsync = ref.watch(currentProfileProvider);
    final currentProfile = currentProfileAsync.valueOrNull;

    final isOwner = currentUser != null &&
        _profile != null &&
        (currentProfile?.username == _profile!.username ||
            currentUser.email?.split('@').first == _profile!.username);

    if (_loading) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_notFound) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.person_off_rounded,
                  size: 64, color: cs.onSurfaceVariant),
              const SizedBox(height: 16),
              Text('User not found',
                  style: TextStyle(color: cs.onSurface, fontSize: 18)),
              const SizedBox(height: 8),
              Text('@${widget.username}',
                  style: TextStyle(color: cs.onSurfaceVariant)),
            ],
          ),
        ),
      );
    }

    final totalVotes = _posts.fold<int>(0, (sum, p) => sum + p.upvotes);
    final joinDate = _profile!.createdAt;
    final joinStr = '${_monthName(joinDate.month)} ${joinDate.year}';

    return Scaffold(
      backgroundColor: cs.surface,
      body: Stack(
        children: [
          // Background Liquid Gradient Mesh for Glass Reflection
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.6, -0.6),
                  radius: 1.2,
                  colors: [
                    cs.primary.withValues(alpha: 0.08),
                    cs.tertiary.withValues(alpha: 0.04),
                    cs.surface,
                  ],
                ),
              ),
            ),
          ),

          CustomScrollView(
            slivers: [
              // AppBar
              SliverAppBar(
                floating: true,
                backgroundColor: cs.surface.withValues(alpha: 0.85),
                surfaceTintColor: Colors.transparent,
                title: Text(
                  '@${_profile!.username}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),

              // Profile Header in Glass Container
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: GlassContainer(
                    borderRadius: 28,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 24),
                    child: Column(
                      children: [
                        // Avatar with Edit Badge
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            UserAvatar(
                              avatarUrl: _profile!.avatarUrl,
                              username: _profile!.username,
                              radius: 52,
                              onTap: isOwner ? _pickAndUpdateAvatar : null,
                            ).animate().scale(
                                  begin: const Offset(0.7, 0.7),
                                  duration: 400.ms,
                                  curve: Curves.elasticOut,
                                ),
                            if (_updatingAvatar)
                              const Positioned.fill(
                                child: CircleAvatar(
                                  backgroundColor: Colors.black45,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 3,
                                  ),
                                ),
                              ),
                            if (isOwner && !_updatingAvatar)
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: SpringPress(
                                  onTap: _pickAndUpdateAvatar,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: cs.primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: cs.surface,
                                        width: 2.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: cs.primary
                                              .withValues(alpha: 0.4),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      Icons.camera_alt_rounded,
                                      size: 16,
                                      color: cs.onPrimary,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        Text(
                          _profile!.username,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Joined $joinStr',
                          style: TextStyle(
                            color: cs.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 16),

                        if (isOwner)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: SpringPress(
                              onTap: _pickAndUpdateAvatar,
                              child: OutlinedButton.icon(
                                onPressed: _pickAndUpdateAvatar,
                                icon: const Icon(Icons.edit_rounded, size: 18),
                                label: const Text('Edit Profile Picture'),
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                ),
                              ),
                            ),
                          ),

                        // Stats Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _StatChip(
                              label: 'Photos',
                              value: '${_posts.length}',
                            ),
                            const SizedBox(width: 16),
                            _StatChip(
                              label: 'Total Votes',
                              value: '$totalVotes',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Section Header
              SliverToBoxAdapter(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Text(
                    'Uploaded Photos',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: cs.onSurface,
                    ),
                  ),
                ),
              ),

              // User's Posts Grid
              if (_posts.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.photo_library_outlined,
                            size: 48,
                            color: cs.onSurfaceVariant.withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No photos uploaded yet',
                            style: TextStyle(
                              color: cs.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverMasonryGrid.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childCount: _posts.length,
                    itemBuilder: (ctx, i) => PhotoCard(post: _posts[i]),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _monthName(int month) {
    const months = [
      '',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return months[month];
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  const _StatChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GlassContainer(
      borderRadius: 16,
      opacity: 0.2,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: cs.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
