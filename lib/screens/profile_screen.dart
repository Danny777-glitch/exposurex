import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/post.dart';
import '../models/profile.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/avatar_actions.dart';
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
          if (isOwner)
            IconButton(
              tooltip: 'Settings',
              onPressed: () async {
                await context.push('/settings');
                if (mounted) _loadProfile();
              },
              icon: const Icon(Icons.settings_outlined),
            ),
          const SizedBox(width: 4),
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
                                              onTap: () => showAvatarPreview(
                                                context,
                                                avatarUrl: _profile!.avatarUrl,
                                                username: _profile!.username,
                                              ),
                                              onLongPress: isOwner
                                                  ? () => showAvatarActionSheet(
                                                        context: context,
                                                        ref: ref,
                                                        currentAvatarUrl:
                                                            _profile!.avatarUrl,
                                                        onBusyChanged: (b) {
                                                          if (mounted) {
                                                            setState(() =>
                                                                _updatingAvatar =
                                                                    b);
                                                          }
                                                        },
                                                        onUpdated: _loadProfile,
                                                      )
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
