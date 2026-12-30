import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/auth_provider.dart';
import '../providers/posts_provider.dart';
import '../providers/theme_provider.dart';
import '../widgets/masonry_feed.dart';
import '../widgets/user_avatar.dart';
import '../widgets/spring_press.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      ref.read(postsProvider.notifier).fetchMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final posts = ref.watch(postsProvider);
    final user = ref.watch(currentUserProvider);
    final profileAsync = ref.watch(currentProfileProvider);
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;

    return Scaffold(
      backgroundColor: cs.surface,
      body: Stack(
        children: [
          // Liquid Glass Ambient Background Mesh
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.8, -0.6),
                  radius: 1.4,
                  colors: [
                    cs.primary.withValues(alpha: isDark ? 0.15 : 0.08),
                    cs.tertiary.withValues(alpha: isDark ? 0.10 : 0.05),
                    cs.surface,
                  ],
                ),
              ),
            ),
          ),
          CustomScrollView(
            controller: _scrollController,
            slivers: [
          // Glassmorphic App Bar
          SliverAppBar(
            floating: true,
            snap: true,
            backgroundColor: cs.surface.withValues(alpha: 0.92),
            surfaceTintColor: Colors.transparent,
            title: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      'Ex',
                      style: TextStyle(
                        color: cs.onPrimary,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'ExposureX',
                  style: TextStyle(
                    color: cs.onSurface,
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
            actions: [
              // Dark mode toggle
              IconButton(
                onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  color: cs.onSurfaceVariant,
                ),
              ),
              // Logged-in User Profile Avatar (Top-Right)
              if (user == null)
                TextButton(
                  onPressed: () => context.push('/auth'),
                  child: Text(
                    'Sign In',
                    style: TextStyle(
                      color: cs.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: profileAsync.when(
                    data: (profile) => UserAvatar(
                      avatarUrl: profile?.avatarUrl ?? '',
                      username: profile?.username ?? user.email ?? 'User',
                      radius: 16,
                      onTap: () => _showUserMenu(context),
                    ),
                    loading: () => CircleAvatar(
                      radius: 16,
                      backgroundColor: cs.primaryContainer,
                      child: const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                    error: (_, __) => UserAvatar(
                      avatarUrl: '',
                      username: user.email ?? 'User',
                      radius: 16,
                      onTap: () => _showUserMenu(context),
                    ),
                  ),
                ),
            ],
          ),

          // Header Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Discover',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: cs.onSurface,
                    ),
                  ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.2),
                  Text(
                    'Stunning photography from creators worldwide',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ).animate().fadeIn(delay: 150.ms),
                ],
              ),
            ),
          ),

          // Feed Content
          posts.when(
            loading: () => const SliverToBoxAdapter(child: _LoadingSkeleton()),
            error: (e, _) => SliverToBoxAdapter(
              child: _ErrorState(
                error: e.toString(),
                onRetry: () => ref.read(postsProvider.notifier).fetchInitial(),
              ),
            ),
            data: (data) {
              if (data.isEmpty) {
                return SliverToBoxAdapter(
                  child: _EmptyState(
                    onUpload: () => context.push('/upload'),
                  ),
                );
              }
              return MasonryFeed(posts: data);
            },
          ),

          // Load More Indicator
          SliverToBoxAdapter(
            child: posts.whenOrNull(
                  data: (_) => ref.read(postsProvider.notifier).isFetchingMore
                      ? const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      : !ref.read(postsProvider.notifier).hasMore
                          ? Padding(
                              padding: const EdgeInsets.all(24),
                              child: Center(
                                child: Text(
                                  "You've seen all the photos ✨",
                                  style: TextStyle(color: cs.onSurfaceVariant),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                ) ??
                const SizedBox.shrink(),
          ),
        ],
      ),
        ],
      ),

      // Bouncy Upload FAB
      floatingActionButton: SpringPress(
        onTap: () {
          if (user == null) {
            context.push('/auth');
          } else {
            context.push('/upload');
          }
        },
        child: FloatingActionButton.extended(
          onPressed: null, // GestureDetector inside SpringPress handles tap
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          icon: const Icon(Icons.add_photo_alternate_rounded),
          label: const Text(
            'Upload',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }

  void _showUserMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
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
            ListTile(
              leading: const Icon(Icons.person_rounded),
              title: const Text('My Profile'),
              onTap: () {
                Navigator.pop(ctx);
                ref.read(currentProfileProvider.future).then((p) {
                  if (p != null && context.mounted) {
                    context.push('/profile/${p.username}');
                  }
                });
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout_rounded),
              title: const Text('Sign Out'),
              onTap: () async {
                Navigator.pop(ctx);
                await Supabase.instance.client.auth.signOut();
                if (context.mounted) context.go('/');
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: List.generate(
          3,
          (i) => Container(
            margin: const EdgeInsets.only(bottom: 16),
            height: 200 + (i * 60).toDouble(),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(24),
            ),
          )
              .animate(onPlay: (c) => c.repeat())
              .shimmer(duration: 1200.ms, color: cs.surface.withValues(alpha: 0.5)),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const SizedBox(height: 40),
            Icon(Icons.wifi_off_rounded, size: 64, color: cs.error),
            const SizedBox(height: 16),
            Text('Could not load posts',
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: cs.onSurface)),
            const SizedBox(height: 8),
            Text(error,
                textAlign: TextAlign.center,
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
            const SizedBox(height: 24),
            FilledButton(onPressed: onRetry, child: const Text('Try Again')),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onUpload;
  const _EmptyState({required this.onUpload});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const SizedBox(height: 60),
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Icon(Icons.photo_camera_rounded,
                  size: 48, color: cs.onPrimaryContainer),
            ),
            const SizedBox(height: 24),
            Text('No photos yet',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface)),
            const SizedBox(height: 8),
            Text('Be the first to share a moment!',
                style: TextStyle(color: cs.onSurfaceVariant)),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onUpload,
              icon: const Icon(Icons.add_photo_alternate_rounded),
              label: const Text('Upload First Photo'),
            ),
          ],
        ),
      ),
    );
  }
}
