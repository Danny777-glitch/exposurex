import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/profile.dart';
import '../models/post.dart';
import '../widgets/photo_card.dart';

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
        setState(() { _notFound = true; _loading = false; });
        return;
      }

      _profile = Profile.fromJson(profileData);

      // Fetch user's posts
      final postsData = await supabase
          .from('posts')
          .select()
          .eq('username', widget.username)
          .order('created_at', ascending: false);

      setState(() {
        _posts = (postsData as List).map((j) => Post.fromJson(j)).toList();
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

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
              Icon(Icons.person_off_rounded, size: 64, color: cs.onSurfaceVariant),
              const SizedBox(height: 16),
              Text('User not found', style: TextStyle(color: cs.onSurface, fontSize: 18)),
              const SizedBox(height: 8),
              Text('@${widget.username}', style: TextStyle(color: cs.onSurfaceVariant)),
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
      body: CustomScrollView(
        slivers: [
          // AppBar
          SliverAppBar(
            floating: true,
            backgroundColor: cs.surface,
            title: Text(
              '@${_profile!.username}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),

          // Profile header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Avatar
                  Container(
                    width: 96, height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: cs.primary, width: 3),
                    ),
                    child: ClipOval(
                      child: CachedNetworkImage(
                        imageUrl: _profile!.avatarUrl,
                        fit: BoxFit.cover,
                        errorWidget: (ctx, url, e) => Container(
                          color: cs.primaryContainer,
                          child: Icon(Icons.person_rounded,
                              color: cs.onPrimaryContainer, size: 48),
                        ),
                      ),
                    ),
                  ).animate().scale(
                    begin: const Offset(0.7, 0.7),
                    duration: 400.ms,
                    curve: Curves.elasticOut,
                  ),
                  const SizedBox(height: 12),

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
                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
                  ),
                  const SizedBox(height: 20),

                  // Stats row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _StatChip(label: 'Photos', value: '${_posts.length}'),
                      const SizedBox(width: 12),
                      _StatChip(label: 'Total Votes', value: '$totalVotes'),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Divider
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Divider(color: cs.outlineVariant),
            ),
          ),

          // Posts grid
          if (_posts.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Text(
                    'No photos yet',
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.all(12),
              sliver: SliverMasonryGrid.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childCount: _posts.length,
                itemBuilder: (ctx, i) => PhotoCard(post: _posts[i]),
              ),
            ),
        ],
      ),
    );
  }

  String _monthName(int month) {
    const months = [
      '', 'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20, fontWeight: FontWeight.w900, color: cs.onPrimaryContainer,
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: cs.onPrimaryContainer.withOpacity(0.7)),
          ),
        ],
      ),
    );
  }
}
