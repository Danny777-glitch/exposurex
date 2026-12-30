import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/post.dart';
import 'auth_provider.dart';

const _pageSize = 12;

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
      state = AsyncValue.data([...state.value ?? [], ...more]);
      _page++;
    } catch (_) {
    } finally {
      _isFetchingMore = false;
    }
  }

  Future<List<Post>> _fetchPage(int page) async {
    final from = page * _pageSize;
    final to = from + _pageSize - 1;

    try {
      // Primary query: Join posts with profiles
      final data = await _supabase
          .from('posts')
          .select('*, profiles:user_id(username, avatar_url)')
          .order('created_at', ascending: false)
          .range(from, to);
      return (data as List).map((j) => Post.fromJson(j)).toList();
    } catch (_) {
      // Fallback query if relation is not explicit FK
      final data = await _supabase
          .from('posts')
          .select()
          .order('created_at', ascending: false)
          .range(from, to);
      return (data as List).map((j) => Post.fromJson(j)).toList();
    }
  }

  void addPost(Post newPost) {
    final current = state.value ?? [];
    state = AsyncValue.data([newPost, ...current]);
  }

  void updatePostVotesLocally(String postId, int newVotes) {
    state = state.whenData((posts) => posts
        .map((p) => p.id == postId ? p.copyWith(upvotes: newVotes) : p)
        .toList());
  }
}

final postsProvider =
    StateNotifierProvider<PostsNotifier, AsyncValue<List<Post>>>((ref) {
  final supabase = ref.watch(supabaseClientProvider);
  return PostsNotifier(supabase);
});
