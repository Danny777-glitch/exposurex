import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../models/post.dart';
import '../models/comment.dart';
import '../providers/auth_provider.dart';
import '../providers/posts_provider.dart';
import '../providers/votes_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/user_avatar.dart';

class PostDetailScreen extends ConsumerStatefulWidget {
  final String postId;
  final Post? post;

  const PostDetailScreen({
    super.key,
    required this.postId,
    this.post,
  });

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  final _commentController = TextEditingController();
  final _commentFocus = FocusNode();
  Post? _post;
  List<Comment> _comments = [];
  Comment? _replyTo;
  bool _loadingComments = true;
  bool _submitting = false;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _post = widget.post;
    _fetchPost();
    _fetchComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocus.dispose();
    super.dispose();
  }

  Future<void> _fetchPost() async {
    try {
      final data = await Supabase.instance.client
          .from('posts')
          .select('*, profiles:user_id(username, avatar_url), comments(count)')
          .eq('id', widget.postId)
          .single();
      if (mounted) setState(() => _post = Post.fromJson(data));
    } catch (_) {
      try {
        final data = await Supabase.instance.client
            .from('posts')
            .select('*, profiles:user_id(username, avatar_url)')
            .eq('id', widget.postId)
            .single();
        if (mounted) setState(() => _post = Post.fromJson(data));
      } catch (_) {}
    }
  }

  Future<void> _fetchComments() async {
    if (mounted) setState(() => _loadingComments = true);
    try {
      final data = await Supabase.instance.client
          .from('comments')
          .select()
          .eq('post_id', widget.postId)
          .order('created_at', ascending: true);
      final flat = (data as List).map((j) => Comment.fromJson(j)).toList();
      if (mounted) {
        setState(() {
          _comments = buildCommentTree(flat);
          if (_post != null) {
            _post = _post!.copyWith(commentCount: flat.length);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load comments: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingComments = false);
    }
  }

  Future<void> _submitComment() async {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      context.push('/auth');
      return;
    }
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    setState(() => _submitting = true);
    try {
      final profile = await ref.read(currentProfileProvider.future);
      final username =
          profile?.username ?? user.email?.split('@').first ?? 'User';
      final avatarUrl = profile?.avatarUrl ?? '';

      final payload = <String, dynamic>{
        'post_id': widget.postId,
        'user_id': user.id,
        'username': username,
        'avatar_url': avatarUrl,
        'content': text,
        'parent_id': _replyTo?.id,
      };

      try {
        await Supabase.instance.client.from('comments').insert(payload);
      } on PostgrestException catch (e) {
        if (e.message.contains('user_id')) {
          payload.remove('user_id');
          await Supabase.instance.client.from('comments').insert(payload);
        } else {
          rethrow;
        }
      }

      _commentController.clear();
      if (mounted) setState(() => _replyTo = null);
      ref.read(postsProvider.notifier).incrementCommentCountLocally(widget.postId, 1);
      await _fetchComments();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Comment failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _confirmDeletePost() async {
    final post = _post;
    if (post == null) return;
    final cs = Theme.of(context).colorScheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: cs.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: cs.outline),
        ),
        title: const Text('Delete photograph?'),
        content: const Text('This permanently removes the post and its comments.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(96, 40),
              backgroundColor: cs.error,
              foregroundColor: cs.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    setState(() => _deleting = true);
    try {
      await ref.read(postsProvider.notifier).deletePost(post);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photograph deleted')),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  void _openFullscreenZoom(String imageUrl) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.95),
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.of(ctx).padding.top + 12,
              right: 16,
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white12,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _vote(int targetVote) async {
    final post = _post;
    if (post == null) return;
    try {
      final previous = ref.read(userVotesProvider)[post.id] ?? 0;
      await ref.read(userVotesProvider.notifier).toggleVote(
            ref: ref,
            postId: post.id,
            currentTotalVotes: post.upvotes,
            targetVote: targetVote,
          );
      final updated = ref.read(userVotesProvider)[post.id] ?? 0;
      final delta = updated - previous;
      if (mounted) {
        setState(() {
          _post = post.copyWith(upvotes: (post.upvotes + delta).clamp(0, 999999));
        });
      }
    } on VoteAuthRequiredException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Sign in to vote'),
            action: SnackBarAction(
              label: 'Sign in',
              textColor: Theme.of(context).colorScheme.onPrimary,
              onPressed: () => context.push('/auth'),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update vote: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final user = ref.watch(currentUserProvider);
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final post = _post;
    final userVote = ref.watch(userVotesProvider)[widget.postId] ?? 0;

    final isOwner = post != null &&
        user != null &&
        ((post.userId != null && post.userId == user.id) ||
            (profile != null && profile.username == post.username));

    return Scaffold(
      appBar: AppBar(
        title: Text(post != null ? '@${post.username}' : 'Photograph'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: cs.outlineVariant),
        ),
        actions: [
          if (isOwner)
            IconButton(
              tooltip: 'Delete post',
              onPressed: _deleting ? null : _confirmDeletePost,
              icon: _deleting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
      body: post == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Hero Photo Frame (tap for fullscreen pinch-to-zoom)
                      GestureDetector(
                        onTap: () => _openFullscreenZoom(post.imageUrl),
                        child: Container(
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: cs.outline),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            children: [
                              Hero(
                                tag: 'post-image-${post.id}',
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxHeight: 460),
                                  child: CachedNetworkImage(
                                    imageUrl: post.imageUrl,
                                    width: double.infinity,
                                    fit: BoxFit.contain,
                                    placeholder: (_, __) => Container(
                                      height: 260,
                                      color: cs.surfaceContainer,
                                      alignment: Alignment.center,
                                      child: const CircularProgressIndicator(
                                          strokeWidth: 2),
                                    ),
                                    errorWidget: (_, __, ___) => Container(
                                      height: 240,
                                      color: cs.surfaceContainer,
                                      alignment: Alignment.center,
                                      child: const Icon(
                                          Icons.broken_image_outlined),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 10,
                                bottom: 10,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: cs.primary.withValues(alpha: 0.85),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.zoom_out_map_rounded,
                                          size: 13, color: cs.onPrimary),
                                      const SizedBox(width: 4),
                                      Text(
                                        'ZOOM',
                                        style: AppTheme.mono(
                                          size: 9.5,
                                          weight: FontWeight.w600,
                                          color: cs.onPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Info Card
                      Container(
                        padding: const EdgeInsets.all(16),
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
                                Expanded(
                                  child: Text(
                                    [
                                      post.category.toUpperCase(),
                                      if (post.cameraMeta.isNotEmpty)
                                        post.cameraMeta.toUpperCase(),
                                    ].join(' · '),
                                    style: AppTheme.mono(
                                      size: 10.5,
                                      weight: FontWeight.w700,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                Text(
                                  timeago.format(post.createdAt).toUpperCase(),
                                  style: AppTheme.mono(
                                    size: 10,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            if (post.caption.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                post.caption,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  height: 1.35,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ],
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => context
                                        .push('/profile/${post.username}'),
                                    child: Row(
                                      children: [
                                        UserAvatar(
                                          avatarUrl: post.avatarUrl,
                                          username: post.username,
                                          radius: 16,
                                        ),
                                        const SizedBox(width: 10),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '@${post.username}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14,
                                              ),
                                            ),
                                            Text(
                                              'VIEW PROFILE',
                                              style: AppTheme.mono(
                                                size: 9.5,
                                                color: cs.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Container(
                                  decoration: BoxDecoration(
                                    color: cs.surfaceContainer,
                                    borderRadius: BorderRadius.circular(100),
                                    border: Border.all(color: cs.outline),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  child: Row(
                                    children: [
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        constraints: const BoxConstraints(),
                                        padding: const EdgeInsets.all(4),
                                        onPressed: () => _vote(1),
                                        icon: Icon(
                                          Icons.keyboard_arrow_up_rounded,
                                          color: userVote == 1
                                              ? cs.primary
                                              : cs.onSurfaceVariant,
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6),
                                        child: Text(
                                          '${post.upvotes}',
                                          style: AppTheme.mono(
                                            size: 13,
                                            weight: FontWeight.w700,
                                            color: cs.onSurface,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        constraints: const BoxConstraints(),
                                        padding: const EdgeInsets.all(4),
                                        onPressed: () => _vote(-1),
                                        icon: Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: userVote == -1
                                              ? cs.error
                                              : cs.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Comments Section
                      Text(
                        'CRITIQUE & COMMENTS (${post.commentCount})',
                        style: AppTheme.mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_loadingComments)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                              child: CircularProgressIndicator(strokeWidth: 2)),
                        )
                      else if (_comments.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: cs.outlineVariant),
                          ),
                          child: Text(
                            'No comments yet. Share feedback on composition, light, or framing.',
                            style: TextStyle(
                              fontSize: 13,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        ..._comments.map((c) => _CommentTile(
                              comment: c,
                              onReply: (target) {
                                setState(() => _replyTo = target);
                                _commentFocus.requestFocus();
                              },
                            )),
                    ],
                  ),
                ),

                // Comment Composer
                Container(
                  padding: EdgeInsets.fromLTRB(
                    12,
                    8,
                    12,
                    MediaQuery.of(context).padding.bottom + 10,
                  ),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerLowest,
                    border: Border(top: BorderSide(color: cs.outlineVariant)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_replyTo != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Text(
                                'REPLYING TO @${_replyTo!.username.toUpperCase()}',
                                style: AppTheme.mono(
                                  size: 10,
                                  weight: FontWeight.w700,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: () => setState(() => _replyTo = null),
                                child: const Icon(Icons.close_rounded, size: 16),
                              ),
                            ],
                          ),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _commentController,
                              focusNode: _commentFocus,
                              enabled: !_submitting,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _submitComment(),
                              decoration: InputDecoration(
                                hintText: user == null
                                    ? 'Sign in to leave a comment...'
                                    : 'Add a comment...',
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            style: IconButton.styleFrom(
                              backgroundColor: cs.primary,
                              foregroundColor: cs.onPrimary,
                            ),
                            onPressed: _submitting ? null : _submitComment,
                            icon: _submitting
                                ? SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: cs.onPrimary,
                                    ),
                                  )
                                : const Icon(Icons.arrow_upward_rounded,
                                    size: 20),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  final Comment comment;
  final ValueChanged<Comment> onReply;
  final int depth;

  const _CommentTile({
    required this.comment,
    required this.onReply,
    this.depth = 0,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(left: depth > 0 ? 22 : 0, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    UserAvatar(
                      avatarUrl: comment.avatarUrl,
                      username: comment.username,
                      radius: 10,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '@${comment.username}',
                      style: AppTheme.mono(
                        size: 11,
                        weight: FontWeight.w700,
                        color: cs.onSurface,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      timeago.format(comment.createdAt),
                      style: AppTheme.mono(
                        size: 10,
                        color: cs.onSurfaceVariant,
                        letterSpacing: 0,
                      ),
                    ),
                    const Spacer(),
                    if (depth == 0)
                      GestureDetector(
                        onTap: () => onReply(comment),
                        child: Text(
                          'REPLY',
                          style: AppTheme.mono(
                            size: 10,
                            weight: FontWeight.w700,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  comment.content,
                  style: const TextStyle(fontSize: 13.5, height: 1.4),
                ),
              ],
            ),
          ),
          if (comment.replies.isNotEmpty) ...[
            const SizedBox(height: 6),
            ...comment.replies.map((r) => _CommentTile(
                  comment: r,
                  onReply: onReply,
                  depth: depth + 1,
                )),
          ],
        ],
      ),
    );
  }
}
