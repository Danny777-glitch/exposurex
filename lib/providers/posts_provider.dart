import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/post.dart';
import 'auth_provider.dart';
import 'theme_provider.dart';

const _pageSize = 12;

final selectedCategoryProvider = StateProvider<String>((ref) => 'All');
final searchQueryProvider = StateProvider<String>((ref) => '');
final isSingleColumnFeedProvider = StateProvider<bool>((ref) {
  return ref.watch(defaultFeedSingleColumnProvider);
});

class PostsNotifier extends StateNotifier<AsyncValue<List<Post>>> {
  final SupabaseClient _supabase;
  int _page = 0;
  bool _hasMore = true;
  bool _isFetchingMore = false;

  PostsNotifier(this._supabase) : super(const AsyncValue.loading()) {
    fetchInitial();
  }

  bool get hasMore => _hasMore;
  bool get isFetchingMore => _isFetchingMore;

  Future<void> fetchInitial() async {
    _page = 0;
    _hasMore = true;
    state = const AsyncValue.loading();
    try {
      final posts = await _fetchPage(0);
      if (posts.length < _pageSize) {
        _hasMore = false;
      }
      state = AsyncValue.data(posts);
      _page = 1;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> fetchMore() async {
    if (!_hasMore || _isFetchingMore) return;
    _isFetchingMore = true;
    try {
      final more = await _fetchPage(_page);
      if (more.length < _pageSize) _hasMore = false;
      final existingIds = (state.value ?? []).map((p) => p.id).toSet();
      final deduped = more.where((p) => !existingIds.contains(p.id)).toList();
      state = AsyncValue.data([...state.value ?? [], ...deduped]);
      _page++;
    } catch (_) {
      // Keep already-loaded posts visible if pagination fails
    } finally {
      _isFetchingMore = false;
    }
  }

  Future<List<Post>> _fetchPage(int page) async {
    final from = page * _pageSize;
    final to = from + _pageSize - 1;

    try {
      final data = await _supabase
          .from('posts')
          .select('*, profiles:user_id(username, avatar_url), comments(count)')
          .order('created_at', ascending: false)
          .range(from, to);
      return (data as List).map((j) => Post.fromJson(j)).toList();
    } catch (_) {
      try {
        final data = await _supabase
            .from('posts')
            .select('*, profiles:user_id(username, avatar_url)')
            .order('created_at', ascending: false)
            .range(from, to);
        return (data as List).map((j) => Post.fromJson(j)).toList();
      } catch (_) {
        final data = await _supabase
            .from('posts')
            .select()
            .order('created_at', ascending: false)
            .range(from, to);
        return (data as List).map((j) => Post.fromJson(j)).toList();
      }
    }
  }

  void addPost(Post newPost) {
    final current = state.value ?? [];
    state = AsyncValue.data([newPost, ...current.where((p) => p.id != newPost.id)]);
  }

  Future<void> deletePost(Post post) async {
    await _supabase.from('posts').delete().eq('id', post.id);

    // Best-effort cleanup of the stored photo object if hosted in our Supabase bucket
    const marker = '/storage/v1/object/public/photos/';
    final idx = post.imageUrl.indexOf(marker);
    if (idx != -1) {
      final storagePath = Uri.decodeComponent(post.imageUrl.substring(idx + marker.length));
      try {
        await _supabase.storage.from('photos').remove([storagePath]);
      } catch (_) {}
    }

    state = state.whenData(
      (posts) => posts.where((p) => p.id != post.id).toList(),
    );
  }

  void updatePostVotesLocally(String postId, int newVotes) {
    state = state.whenData((posts) => posts
        .map((p) => p.id == postId ? p.copyWith(upvotes: newVotes) : p)
        .toList());
  }

  void incrementCommentCountLocally(String postId, int delta) {
    state = state.whenData((posts) => posts
        .map((p) => p.id == postId
            ? p.copyWith(commentCount: (p.commentCount + delta).clamp(0, 999999))
            : p)
        .toList());
  }
}

final postsProvider =
    StateNotifierProvider<PostsNotifier, AsyncValue<List<Post>>>((ref) {
  final supabase = ref.watch(supabaseClientProvider);
  return PostsNotifier(supabase);
});

final filteredPostsProvider = Provider<AsyncValue<List<Post>>>((ref) {
  final postsAsync = ref.watch(postsProvider);
  final category = ref.watch(selectedCategoryProvider);
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();

  return postsAsync.whenData((posts) {
    return posts.where((p) {
      final matchesCategory =
          category == 'All' || p.category.toLowerCase() == category.toLowerCase();
      final matchesQuery = query.isEmpty ||
          p.caption.toLowerCase().contains(query) ||
          p.username.toLowerCase().contains(query) ||
          p.cameraMeta.toLowerCase().contains(query) ||
          p.category.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  });
});
