import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/post.dart';
import 'auth_provider.dart';

const _pageSize = 12;

final _mockPosts = [
  Post(
    id: 'mock-1',
    imageUrl: 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?q=80&w=1000&auto=format&fit=crop',
    caption: 'Majestic Yosemite Valley at dusk 🏔️✨ #nature #landscape',
    username: 'alex_outdoors',
    avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?q=80&w=200&auto=format&fit=crop',
    upvotes: 342,
    commentCount: 18,
    createdAt: DateTime.now().subtract(const Duration(hours: 3)),
    aspectRatio: 0.8,
  ),
  Post(
    id: 'mock-2',
    imageUrl: 'https://images.unsplash.com/photo-1518709268805-4e9042af9f23?q=80&w=1000&auto=format&fit=crop',
    caption: 'Neon lights reflections in Tokyo streets 🌃 #tokyo #streetphotography',
    username: 'kenji_photo',
    avatarUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?q=80&w=200&auto=format&fit=crop',
    upvotes: 890,
    commentCount: 42,
    createdAt: DateTime.now().subtract(const Duration(hours: 6)),
    aspectRatio: 1.2,
  ),
  Post(
    id: 'mock-3',
    imageUrl: 'https://images.unsplash.com/photo-1492691527719-9d1e07e534b4?q=80&w=1000&auto=format&fit=crop',
    caption: 'Golden hour portraits by the coast 🌅',
    username: '_danny_.777',
    avatarUrl: 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?q=80&w=200&auto=format&fit=crop',
    upvotes: 124,
    commentCount: 9,
    createdAt: DateTime.now().subtract(const Duration(hours: 12)),
    aspectRatio: 0.9,
  ),
  Post(
    id: 'mock-4',
    imageUrl: 'https://images.unsplash.com/photo-1513836279014-a89f7a76ae86?q=80&w=1000&auto=format&fit=crop',
    caption: 'Sunbeams through the redwood forest 🌲',
    username: 'sara_lens',
    avatarUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?q=80&w=200&auto=format&fit=crop',
    upvotes: 512,
    commentCount: 23,
    createdAt: DateTime.now().subtract(const Duration(days: 1)),
    aspectRatio: 1.1,
  ),
];

class PostsNotifier extends StateNotifier<AsyncValue<List<Post>>> {
  final SupabaseClient _supabase;
  int _page = 0;
  bool _hasMore = true;
  bool _isFetchingMore = false;
  bool _isUsingMock = false;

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
      if (posts.isEmpty) {
        // Fallback to mock if empty database
        _isUsingMock = true;
        _hasMore = false;
        state = AsyncValue.data(_mockPosts);
      } else {
        if (posts.length < _pageSize) _hasMore = false;
        state = AsyncValue.data(posts);
        _page = 1;
      }
    } catch (e) {
      // Fallback to mock on network error / host lookup error
      _isUsingMock = true;
      _hasMore = false;
      state = AsyncValue.data(_mockPosts);
    }
  }

  Future<void> fetchMore() async {
    if (!_hasMore || _isFetchingMore || _isUsingMock) return;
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
    final data = await _supabase
        .from('posts')
        .select()
        .order('created_at', ascending: false)
        .range(from, to);
    return (data as List).map((j) => Post.fromJson(j)).toList();
  }

  void addPost(Post newPost) {
    final current = state.value ?? [];
    state = AsyncValue.data([newPost, ...current]);
  }

  Future<void> updateVotes(String postId, int newVotes) async {
    if (!_isUsingMock) {
      try {
        await _supabase
            .from('posts')
            .update({'upvotes': newVotes}).eq('id', postId);
      } catch (_) {}
    }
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
