import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/post.dart';
import '../models/comment.dart';
import '../providers/auth_provider.dart';

class PostDetailScreen extends ConsumerStatefulWidget {
  final String postId;
  final Post? post;

  const PostDetailScreen({super.key, required this.postId, this.post});

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  final _commentController = TextEditingController();
  List<Comment> _comments = [];
  bool _loadingComments = true;
  bool _submitting = false;
  Post? _post;
  int _voteOffset = 0;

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
    super.dispose();
  }

  Future<void> _fetchPost() async {
    try {
      final data = await Supabase.instance.client
          .from('posts')
          .select()
          .eq('id', widget.postId)
          .single();
      if (mounted) setState(() => _post = Post.fromJson(data));
    } catch (_) {}
  }

  Future<void> _fetchComments() async {
    setState(() => _loadingComments = true);
    try {
      final data = await Supabase.instance.client
          .from('comments')
          .select()
          .eq('post_id', widget.postId)
          .order('created_at', ascending: true);
      final flat = (data as List).map((j) => Comment.fromJson(j)).toList();
      if (mounted) setState(() => _comments = buildCommentTree(flat));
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
      await Supabase.instance.client.from('comments').insert({
        'post_id': widget.postId,
        'username': profile?.username ?? user.email,
        'avatar_url': profile?.avatarUrl ??
            'https://i.pravatar.cc/150?u=${user.email}',
        'content': text,
        'parent_id': null,
      });
      _commentController.clear();
      await _fetchComments();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final user = ref.watch(currentUserProvider);
    final totalVotes = (_post?.upvotes ?? 0) + _voteOffset;

    return Scaffold(
      backgroundColor: cs.surface,
      body: CustomScrollView(
        slivers: [
          // Image AppBar
          SliverAppBar(
            expandedHeight: 360,
            pinned: true,
            backgroundColor: cs.surface,
            flexibleSpace: FlexibleSpaceBar(
              background: _post != null
                  ? Hero(
                      tag: 'post-${widget.postId}',
                      child: CachedNetworkImage(
                        imageUrl: _post!.imageUrl,
                        fit: BoxFit.cover,
                      ),
                    )
                  : Container(color: cs.surfaceContainerHigh),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Caption
                  if (_post != null)
                    Text(
                      _post!.caption,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                      ),
                    ).animate().fadeIn().slideY(begin: 0.2),

                  const SizedBox(height: 12),

                  // Author + votes row
                  if (_post != null)
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => context.push('/profile/${_post!.username}'),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundImage:
                                    NetworkImage(_post!.avatarUrl),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _post!.username,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: cs.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        // Vote buttons
                        Container(
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.keyboard_arrow_up_rounded),
                                color: cs.primary,
                                onPressed: () => setState(() => _voteOffset++),
                              ),
                              Text(
                                '$totalVotes',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: cs.onSurface,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                                color: cs.error,
                                onPressed: () => setState(() => _voteOffset--),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                  const Divider(height: 32),

                  // Comments header
                  Text(
                    'Comments (${_comments.length})',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Comment list
                  if (_loadingComments)
                    const Center(child: CircularProgressIndicator())
                  else if (_comments.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          'No comments yet. Be the first! 💬',
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                      ),
                    )
                  else
                    ..._comments.map((c) => _CommentTile(comment: c)),
                ],
              ),
            ),
          ),
        ],
      ),

      // Comment input
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 16, right: 16, bottom: 8,
            top: MediaQuery.of(context).viewInsets.bottom > 0 ? 8 : 0,
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _commentController,
                  decoration: InputDecoration(
                    hintText: user == null
                        ? 'Sign in to comment...'
                        : 'Add a comment...',
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                  ),
                  onTap: () {
                    if (user == null) context.push('/auth');
                  },
                  readOnly: user == null,
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _submitting ? null : _submitComment,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(52, 52),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                child: _submitting
                    ? const SizedBox(
                        height: 18, width: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white))
                    : const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  final Comment comment;
  final int depth;
  const _CommentTile({required this.comment, this.depth = 0});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(left: depth * 20.0, bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (depth > 0)
            Container(
              width: 2, height: 40,
              color: cs.outline.withOpacity(0.3),
              margin: const EdgeInsets.only(right: 10),
            ),
          CircleAvatar(
            radius: 14,
            backgroundImage: NetworkImage(comment.avatarUrl),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      comment.username,
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: cs.onSurface, fontSize: 13),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      comment.timeAgo,
                      style: TextStyle(color: cs.onSurfaceVariant, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(comment.content,
                    style: TextStyle(color: cs.onSurface, fontSize: 14)),
                if (comment.replies.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ...comment.replies.map(
                    (r) => _CommentTile(comment: r, depth: depth + 1),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
