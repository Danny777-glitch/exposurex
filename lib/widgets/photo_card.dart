import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../models/post.dart';
import '../providers/votes_provider.dart';
import 'user_avatar.dart';
import 'glass_container.dart';
import 'spring_press.dart';

class PhotoCard extends ConsumerWidget {
  final Post post;
  const PhotoCard({super.key, required this.post});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final userVotes = ref.watch(userVotesProvider);
    final userVote = userVotes[post.id] ?? 0;

    final isNetwork = post.imageUrl.startsWith('http://') || post.imageUrl.startsWith('https://');

    return SpringPress(
      onTap: () {
        context.push('/post/${post.id}', extra: post);
      },
      child: GlassContainer(
        borderRadius: 24,
        opacity: 0.08,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Image
            Hero(
              tag: 'post-image-${post.id}',
              child: AspectRatio(
                aspectRatio: 1 / post.aspectRatio,
                child: isNetwork
                    ? CachedNetworkImage(
                        imageUrl: post.imageUrl,
                        fit: BoxFit.cover,
                        placeholder: (ctx, url) => Container(
                          color: cs.surfaceContainerHigh,
                          child: Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: cs.primary,
                            ),
                          ),
                        ),
                        errorWidget: (ctx, url, e) => Container(
                          color: cs.surfaceContainerHigh,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.image_not_supported_rounded,
                                color: cs.onSurfaceVariant,
                                size: 32,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Image unavailable',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : (post.imageUrl.isNotEmpty && File(post.imageUrl).existsSync()
                        ? Image.file(
                            File(post.imageUrl),
                            fit: BoxFit.cover,
                          )
                        : Container(
                            color: cs.surfaceContainerHigh,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.image_not_supported_rounded,
                                  color: cs.onSurfaceVariant,
                                  size: 32,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Image unavailable',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          )),
              ),
            ),

            // Content Padding
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Caption
                  if (post.caption.isNotEmpty) ...[
                    Text(
                      post.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Creator Info (Username & Profile Picture)
                  GestureDetector(
                    onTap: () {
                      context.push('/profile/${post.username}');
                    },
                    child: Row(
                      children: [
                        UserAvatar(
                          avatarUrl: post.avatarUrl,
                          username: post.username,
                          radius: 12,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            post.username,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Actions Row: Bouncy Vote Bar + Comment Count
                  Row(
                    children: [
                      // Votes Pill
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHigh.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _BouncyVoteButton(
                              icon: Icons.keyboard_arrow_up_rounded,
                              active: userVote == 1,
                              activeColor: cs.primary,
                              onTap: () {
                                ref.read(userVotesProvider.notifier).toggleVote(
                                      ref: ref,
                                      postId: post.id,
                                      currentTotalVotes: post.upvotes,
                                      targetVote: 1,
                                    );
                              },
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: Text(
                                '${post.upvotes}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: userVote != 0
                                      ? (userVote == 1 ? cs.primary : cs.error)
                                      : cs.onSurface,
                                ),
                              ),
                            ),
                            _BouncyVoteButton(
                              icon: Icons.keyboard_arrow_down_rounded,
                              active: userVote == -1,
                              activeColor: cs.error,
                              onTap: () {
                                ref.read(userVotesProvider.notifier).toggleVote(
                                      ref: ref,
                                      postId: post.id,
                                      currentTotalVotes: post.upvotes,
                                      targetVote: -1,
                                    );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Comment Count
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 14,
                        color: cs.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${post.commentCount}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BouncyVoteButton extends StatefulWidget {
  final IconData icon;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _BouncyVoteButton({
    required this.icon,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  State<_BouncyVoteButton> createState() => _BouncyVoteButtonState();
}

class _BouncyVoteButtonState extends State<_BouncyVoteButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _bounceAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _bounceAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.45), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.45, end: 1.0), weight: 50),
    ]).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    _controller.forward(from: 0.0);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: _handleTap,
      behavior: HitTestBehavior.opaque,
      child: ScaleTransition(
        scale: _bounceAnim,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Icon(
            widget.icon,
            size: 20,
            color: widget.active ? widget.activeColor : cs.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
