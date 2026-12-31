import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';

import '../models/post.dart';
import '../providers/posts_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/masonry_feed.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final VoidCallback onTapUpload;
  const HomeScreen({super.key, required this.onTapUpload});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 320) {
      ref.read(postsProvider.notifier).fetchMore();
    }
  }

  String _friendlyError(Object err) {
    final msg = err.toString();
    if (msg.contains('SocketException') || msg.contains('Failed host lookup')) {
      return 'Cannot reach Supabase server. Check internet or set Android Private DNS to one.one.one.one.';
    }
    return msg;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final filteredPosts = ref.watch(filteredPostsProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final isSingleColumn = ref.watch(isSingleColumnFeedProvider);
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;

    return Scaffold(
      body: RefreshIndicator(
        color: cs.primary,
        backgroundColor: cs.surfaceContainerLowest,
        onRefresh: () => ref.read(postsProvider.notifier).fetchInitial(),
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Editorial top header
            SliverAppBar(
              floating: true,
              snap: true,
              backgroundColor: cs.surface.withValues(alpha: 0.94),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Container(height: 1, color: cs.outlineVariant),
              ),
              title: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: cs.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'EX',
                      style: AppTheme.mono(
                        size: 11,
                        weight: FontWeight.w800,
                        color: cs.onPrimary,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text('ExposureX'),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Search shots',
                  onPressed: () {
                    setState(() {
                      _showSearch = !_showSearch;
                      if (!_showSearch) {
                        _searchController.clear();
                        ref.read(searchQueryProvider.notifier).state = '';
                      }
                    });
                  },
                  icon: Icon(_showSearch ? Icons.close_rounded : Icons.search_rounded),
                ),
                IconButton(
                  tooltip: isSingleColumn ? '2-column grid' : 'Single-column print',
                  onPressed: () => ref
                      .read(isSingleColumnFeedProvider.notifier)
                      .state = !isSingleColumn,
                  icon: Icon(
                    isSingleColumn
                        ? Icons.grid_view_rounded
                        : Icons.view_agenda_outlined,
                  ),
                ),
                IconButton(
                  tooltip: isDark ? 'Light mode' : 'Darkroom mode',
                  onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
                  icon: Icon(
                    isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                ),
                const SizedBox(width: 4),
              ],
            ),

            // Optional search input
            if (_showSearch)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                  child: TextField(
                    controller: _searchController,
                    autofocus: true,
                    onChanged: (v) =>
                        ref.read(searchQueryProvider.notifier).state = v,
                    decoration: InputDecoration(
                      hintText: 'Search caption, @photographer, or camera...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                ref.read(searchQueryProvider.notifier).state = '';
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                  ),
                ),
              ),

            // Category pill bar
            SliverToBoxAdapter(
              child: SizedBox(
                height: 56,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                  itemCount: Post.categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final cat = Post.categories[index];
                    final active = cat == selectedCategory;
                    return GestureDetector(
                      onTap: () =>
                          ref.read(selectedCategoryProvider.notifier).state = cat,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: active ? cs.primary : cs.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(
                            color: active ? cs.primary : cs.outline,
                            width: 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          cat.toUpperCase(),
                          style: AppTheme.mono(
                            size: 11,
                            weight: FontWeight.w600,
                            color: active ? cs.onPrimary : cs.onSurfaceVariant,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // Feed states
            filteredPosts.when(
              loading: () => SliverPadding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 108),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => Shimmer.fromColors(
                      baseColor: cs.surfaceContainerLowest,
                      highlightColor: cs.surfaceContainerHigh,
                      child: Container(
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: cs.outline),
                        ),
                      ),
                    ),
                    childCount: 6,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.72,
                  ),
                ),
              ),
              error: (err, _) => SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 110),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: cs.outline),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.wifi_off_rounded,
                              size: 36, color: cs.onSurface),
                          const SizedBox(height: 12),
                          Text(
                            'FEED CONNECTION FAILED',
                            style: AppTheme.mono(
                              size: 12,
                              weight: FontWeight.w700,
                              color: cs.onSurface,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _friendlyError(err),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: cs.onSurfaceVariant,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () =>
                                ref.read(postsProvider.notifier).fetchInitial(),
                            child: const Text('Retry Connection'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              data: (posts) {
                if (posts.isEmpty) {
                  final hasFilter = selectedCategory != 'All' ||
                      _searchController.text.isNotEmpty;
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 110),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: cs.outline),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.photo_camera_outlined,
                                  size: 38, color: cs.onSurface),
                              const SizedBox(height: 12),
                              Text(
                                hasFilter
                                    ? 'No matching shots'
                                    : 'No photographs yet',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                hasFilter
                                    ? 'Try clearing your search or switching category.'
                                    : 'Be the first to share a frame on ExposureX.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: hasFilter
                                    ? () {
                                        _searchController.clear();
                                        ref
                                            .read(searchQueryProvider.notifier)
                                            .state = '';
                                        ref
                                            .read(selectedCategoryProvider
                                                .notifier)
                                            .state = 'All';
                                      }
                                    : widget.onTapUpload,
                                child: Text(
                                  hasFilter
                                      ? 'Clear Filters'
                                      : 'Upload First Photo',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }

                return MasonryFeed(
                  posts: posts,
                  singleColumn: isSingleColumn,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
