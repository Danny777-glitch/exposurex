import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_provider.dart';
import 'posts_provider.dart';

final userVotesProvider =
    StateNotifierProvider<UserVotesNotifier, Map<String, int>>((ref) {
  final supabase = ref.watch(supabaseClientProvider);
  final user = ref.watch(currentUserProvider);
  return UserVotesNotifier(supabase, user?.id);
});

class UserVotesNotifier extends StateNotifier<Map<String, int>> {
  final SupabaseClient _supabase;
  final String? _userId;

  UserVotesNotifier(this._supabase, this._userId) : super({}) {
    fetchVotes();
  }

  Future<void> fetchVotes() async {
    if (_userId == null) return;
    try {
      final res = await _supabase
          .from('post_votes')
          .select('post_id, vote_type')
          .eq('user_id', _userId!);
      final map = <String, int>{};
      for (final row in (res as List)) {
        map[row['post_id'].toString()] = (row['vote_type'] as num).toInt();
      }
      state = map;
    } catch (_) {
      // Handles missing table or offline
    }
  }

  Future<void> toggleVote({
    required WidgetRef ref,
    required String postId,
    required int currentTotalVotes,
    required int targetVote, // 1 for upvote, -1 for downvote
  }) async {
    final currentVote = state[postId] ?? 0;
    int newVote = 0;
    int voteDelta = 0;

    if (currentVote == targetVote) {
      // Toggle off
      newVote = 0;
      voteDelta = -targetVote;
    } else {
      // Change or add vote
      newVote = targetVote;
      voteDelta = targetVote - currentVote;
    }

    final newTotalVotes = (currentTotalVotes + voteDelta).clamp(0, 999999);

    // 1. Optimistically update local user vote map
    state = {...state, postId: newVote};

    // 2. Optimistically update post upvotes count in postsProvider
    ref.read(postsProvider.notifier).updatePostVotesLocally(postId, newTotalVotes);

    if (_userId == null) return;

    // 3. Persist to Supabase DB
    try {
      if (newVote == 0) {
        await _supabase
            .from('post_votes')
            .delete()
            .eq('post_id', postId)
            .eq('user_id', _userId!);
      } else {
        await _supabase.from('post_votes').upsert({
          'post_id': postId,
          'user_id': _userId!,
          'vote_type': newVote,
        });
      }

      await _supabase
          .from('posts')
          .update({'upvotes': newTotalVotes})
          .eq('id', postId);
    } catch (_) {
      // Best-effort database sync
    }
  }
}
