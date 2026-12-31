import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/post.dart';
import '../models/profile.dart';
import '../providers/auth_provider.dart';
import '../providers/posts_provider.dart';
import '../providers/votes_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/photo_card.dart';
import '../widgets/user_avatar.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  final String username;
  final bool embedded;

  const ProfileScreen({
    super.key,
    required this.username,
    this.embedded = false,
  });

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Profile? _profile;
  List<Post> _posts = [];
  bool _loading = true;
  bool _notFound = false;
  bool _updatingAvatar = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _loadError = null;
        _notFound = false;
      });
    }
    try {
      final supabase = Supabase.instance.client;
      final profileData = await supabase
          .from('profiles')
          .select()
          .eq('username', widget.username)
          .maybeSingle();

      if (profileData == null) {
        if (mounted) {
          setState(() {
            _notFound = true;
            _loading = false;
          });
        }
        return;
      }

      final loadedProfile = Profile.fromJson(profileData);
      List<dynamic> postsData;
      try {
        postsData = await supabase
            .from('posts')
            .select('*, profiles:user_id(username, avatar_url), comments(count)')
            .eq('user_id', loadedProfile.id)
            .order('created_at', ascending: false);
      } catch (_) {
        postsData = await supabase
            .from('posts')
            .select('*, profiles:user_id(username, avatar_url)')
            .eq('username', loadedProfile.username)
            .order('created_at', ascending: false);
      }

      if (mounted) {
        setState(() {
          _profile = loadedProfile;
          _posts = postsData.map((j) => Post.fromJson(j)).toList();
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _pickAndUpdateAvatar() async {
    final picker = ImagePicker();
    await showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from Gallery'),
              onTap: () async {
                Navigator.pop(ctx);
                final picked = await picker.pickImage(
                  source: ImageSource.gallery,
                  maxWidth: 800,
                  imageQuality: 85,
                );
                if (picked != null) _uploadAvatar(File(picked.path));
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a Photo'),
              onTap: () async {
                Navigator.pop(ctx);
                final picked = await picker.pickImage(
                  source: ImageSource.camera,
                  maxWidth: 800,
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

      final ext = file.path.split('.').last.toLowerCase();
      final storagePath =
          '${user.id}/${DateTime.now().millisecondsSinceEpoch}.$ext';

      await supabase.storage.from('avatars').upload(
            storagePath,
            file,
            fileOptions: const FileOptions(upsert: true),
          );

      final avatarUrl =
          supabase.storage.from('avatars').getPublicUrl(storagePath);

      await supabase
          .from('profiles')
          .update({'avatar_url': avatarUrl}).eq('id', user.id);

      ref.invalidate(currentProfileProvider);
      ref.invalidate(postsProvider);
      await _loadProfile();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile photo updated')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Avatar update failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingAvatar = false);
    }
  }

  Future<void> _editProfileSheet() async {
    final profile = _profile;
    final user = ref.read(currentUserProvider);
    if (profile == null || user == null) return;

    final nameCtrl = TextEditingController(text: profile.username);
    final bioCtrl = TextEditingController(text: profile.bio);
    bool saving = false;
    String? err;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'EDIT PROFILE',
                style: AppTheme.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Username'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bioCtrl,
                maxLines: 3,
                maxLength: 160,
                decoration: const InputDecoration(
                  labelText: 'Bio',
                  hintText: 'What do you shoot?',
                ),
              ),
              if (err != null) ...[
                const SizedBox(height: 8),
                Text(err!,
                    style:
                        TextStyle(color: Theme.of(ctx).colorScheme.error)),
              ],
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        final newName = nameCtrl.text.trim();
                        if (newName.length < 3) {
                          setSheetState(
                              () => err = 'Username must be 3+ characters');
                          return;
                        }
                        setSheetState(() {
                          saving = true;
                          err = null;
                        });
                        try {
                          final supabase = Supabase.instance.client;
                          try {
                            await supabase.from('profiles').update({
                              'username': newName,
                              'bio': bioCtrl.text.trim(),
                            }).eq('id', user.id);
                          } on PostgrestException catch (e) {
                            if (e.message.contains('bio')) {
                              await supabase.from('profiles').update({
                                'username': newName,
                              }).eq('id', user.id);
                            } else {
                              rethrow;
                            }
                          }
                          ref.invalidate(currentProfileProvider);
                          ref.invalidate(postsProvider);
                          if (ctx.mounted) Navigator.pop(ctx);
                          await _loadProfile();
                        } catch (e) {
                          setSheetState(() {
                            saving = false;
                            err = e.toString();
                          });
                        }
                      },
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save Changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    await Supabase.instance.client.auth.signOut();
    ref.invalidate(currentProfileProvider);
    ref.invalidate(userVotesProvider);
    if (mounted && !widget.embedded && context.canPop()) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final currentUser = ref.watch(currentUserProvider);
    final isOwner = currentUser != null &&
        _profile != null &&
        currentUser.id == _profile!.id;

    final bottomPad = widget.embedded ? 108.0 : 32.0;

    return Scaffold(
      appBar: AppBar(
        title: Text('@${_profile?.username ?? widget.username}'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: cs.outlineVariant),
        ),
        actions: [
          if (isOwner) ...[
            IconButton(
              tooltip: 'Edit profile',
              onPressed: _editProfileSheet,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Sign out',
              onPressed: _signOut,
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_loadError!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _loadProfile,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : _notFound
                  ? const Center(child: Text('User not found'))
                  : RefreshIndicator(
                      color: cs.primary,
                      onRefresh: _loadProfile,
                      child: CustomScrollView(
                        slivers: [
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: cs.surfaceContainerLowest,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: cs.outline),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Stack(
                                          children: [
                                            UserAvatar(
                                              avatarUrl: _profile!.avatarUrl,
                                              username: _profile!.username,
                                              radius: 36,
                                              onTap: isOwner
                                                  ? _pickAndUpdateAvatar
                                                  : null,
                                            ),
                                            if (_updatingAvatar)
                                              const Positioned.fill(
                                                child: CircleAvatar(
                                                  backgroundColor:
                                                      Colors.black45,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '@${_profile!.username}',
                                                style: const TextStyle(
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.w700,
                                                  letterSpacing: -0.4,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                '${_posts.length} SHOTS · ${_posts.fold<int>(0, (s, p) => s + p.upvotes)} UPVOTES',
                                                style: AppTheme.mono(
                                                  size: 10.5,
                                                  color: cs.onSurfaceVariant,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (_profile!.bio.isNotEmpty) ...[
                                      const SizedBox(height: 14),
                                      Text(
                                        _profile!.bio,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: cs.onSurfaceVariant,
                                          height: 1.45,
                                        ),
                                      ),
                                    ],
                                    if (isOwner) ...[
                                      const SizedBox(height: 14),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: OutlinedButton(
                                              onPressed: _pickAndUpdateAvatar,
                                              child: const Text('Change Photo'),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: OutlinedButton(
                                              onPressed: _editProfileSheet,
                                              child: const Text('Edit Profile'),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (_posts.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Padding(
                                  padding: EdgeInsets.only(bottom: bottomPad),
                                  child: Text(
                                    'No photographs published yet.',
                                    style: TextStyle(color: cs.onSurfaceVariant),
                                  ),
                                ),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(14, 0, 14, bottomPad),
                              sliver: SliverMasonryGrid.count(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childCount: _posts.length,
                                itemBuilder: (_, i) => PhotoCard(post: _posts[i]),
                              ),
                            ),
                        ],
                      ),
                    ),
    );
  }
}
