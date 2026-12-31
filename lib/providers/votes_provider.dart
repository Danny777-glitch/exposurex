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

class VoteAuthRequiredException implements Exception {
  const VoteAuthRequiredException();
}

class UserVotesNotifier extends StateNotifier<Map<String, int>> {
  final SupabaseClient _supabase;
  final String? _userId;

  UserVotesNotifier(this._supabase, this._userId) : super({}) {
    fetchVotes();
  }

  Future<void> fetchVotes() async {
    final userId = _userId;
    if (userId == null) {
      state = {};
      return;
    }
    try {
      final res = await _supabase
          .from('post_votes')
          .select('post_id, vote_type')
          .eq('user_id', userId);
      final map = <String, int>{};
      for (final row in (res as List)) {
        map[row['post_id'].toString()] = (row['vote_type'] as num).toInt();
      }
      state = map;
    } catch (_) {}
  }

  Future<void> toggleVote({
    required WidgetRef ref,
    required String postId,
    required int currentTotalVotes,
    required int targetVote,
  }) async {
    final userId = _userId;
    if (userId == null) {
      throw const VoteAuthRequiredException();
    }

    final previousVote = state[postId] ?? 0;
    final newVote = previousVote == targetVote ? 0 : targetVote;
    final voteDelta = newVote - previousVote;
    final newTotalVotes = (currentTotalVotes + voteDelta).clamp(0, 999999);

    state = {...state, postId: newVote};
    ref.read(postsProvider.notifier).updatePostVotesLocally(postId, newTotalVotes);

    try {
      if (newVote == 0) {
        await _supabase
            .from('post_votes')
            .delete()
            .eq('post_id', postId)
            .eq('user_id', userId);
      } else {
        await _supabase.from('post_votes').upsert({
          'post_id': postId,
          'user_id': userId,
          'vote_type': newVote,
        });
      }

      await _supabase
          .from('posts')
          .update({'upvotes': newTotalVotes})
          .eq('id', postId);
    } catch (e) {
      // Revert optimistic state if persistence failed
      state = {...state, postId: previousVote};
      ref.read(postsProvider.notifier).updatePostVotesLocally(postId, currentTotalVotes);
      rethrow;
    }
  }
}
