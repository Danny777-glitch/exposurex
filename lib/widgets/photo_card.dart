import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../models/post.dart';
import '../providers/votes_provider.dart';
import '../theme/app_theme.dart';
import 'user_avatar.dart';

class PhotoCard extends ConsumerWidget {
  final Post post;
  final bool singleColumn;

  const PhotoCard({
    super.key,
    required this.post,
    this.singleColumn = false,
  });

  Future<void> _handleVote(
    BuildContext context,
    WidgetRef ref,
    int targetVote,
  ) async {
    try {
      await ref.read(userVotesProvider.notifier).toggleVote(
            ref: ref,
            postId: post.id,
            currentTotalVotes: post.upvotes,
            targetVote: targetVote,
          );
    } on VoteAuthRequiredException {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Sign in to vote on photographs'),
            action: SnackBarAction(
              label: 'Sign in',
              textColor: Theme.of(context).colorScheme.onPrimary,
              onPressed: () => context.push('/auth'),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save vote: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final userVotes = ref.watch(userVotesProvider);
    final userVote = userVotes[post.id] ?? 0;

    final isNetwork = post.imageUrl.startsWith('http://') ||
        post.imageUrl.startsWith('https://');

    final metaLine = [
      post.category.toUpperCase(),
      if (post.cameraMeta.isNotEmpty) post.cameraMeta.toUpperCase(),
    ].join(' · ');

    return Material(
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: cs.outline, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/post/${post.id}', extra: post),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Photograph frame
            Hero(
              tag: 'post-image-${post.id}',
              child: AspectRatio(
                aspectRatio: singleColumn ? 4 / 3 : 1 / post.aspectRatio,
                child: _buildImage(context, cs, isNetwork),
              ),
            ),

            // Card footer
            Padding(
              padding: EdgeInsets.all(singleColumn ? 16 : 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    metaLine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.mono(
                      size: 10,
                      weight: FontWeight.w600,
                      color: cs.onSurfaceVariant,
                      letterSpacing: 0.7,
                    ),
                  ),
                  if (post.caption.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      post.caption,
                      maxLines: singleColumn ? 3 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: singleColumn ? 16 : 13.5,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                        letterSpacing: -0.2,
                        color: cs.onSurface,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),

                  // Creator + actions
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => context.push('/profile/${post.username}'),
                          child: Row(
                            children: [
                              UserAvatar(
                                avatarUrl: post.avatarUrl,
                                username: post.username,
                                radius: 11,
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  '@${post.username}',
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.mono(
                                    size: 11,
                                    weight: FontWeight.w500,
                                    color: cs.onSurfaceVariant,
                                    letterSpacing: 0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),

                      // Monochrome vote pill
                      Container(
                        decoration: BoxDecoration(
                          color: cs.surfaceContainer,
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(color: cs.outlineVariant, width: 1),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _VoteIcon(
                              icon: Icons.keyboard_arrow_up_rounded,
                              active: userVote == 1,
                              onTap: () => _handleVote(context, ref, 1),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: Text(
                                '${post.upvotes}',
                                style: AppTheme.mono(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: cs.onSurface,
                                  letterSpacing: 0,
                                ),
                              ),
                            ),
                            _VoteIcon(
                              icon: Icons.keyboard_arrow_down_rounded,
                              active: userVote == -1,
                              onTap: () => _handleVote(context, ref, -1),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),

                      // Comment badge
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 13,
                            color: cs.onSurfaceVariant,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${post.commentCount}',
                            style: AppTheme.mono(
                              size: 11,
                              color: cs.onSurfaceVariant,
                              letterSpacing: 0,
                            ),
                          ),
                        ],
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

  Widget _buildImage(BuildContext context, ColorScheme cs, bool isNetwork) {
    Widget broken() => Container(
          color: cs.surfaceContainer,
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.broken_image_outlined,
                  color: cs.onSurfaceVariant, size: 28),
              const SizedBox(height: 6),
              Text(
                'UNAVAILABLE',
                style: AppTheme.mono(size: 10, color: cs.onSurfaceVariant),
              ),
            ],
          ),
        );

    if (isNetwork) {
      return CachedNetworkImage(
        imageUrl: post.imageUrl,
        fit: BoxFit.cover,
        placeholder: (_, __) => Shimmer.fromColors(
          baseColor: cs.surfaceContainer,
          highlightColor: cs.surfaceContainerHigh,
          child: Container(color: cs.surfaceContainer),
        ),
        errorWidget: (_, __, ___) => broken(),
      );
    }

    if (post.imageUrl.isNotEmpty && File(post.imageUrl).existsSync()) {
      return Image.file(File(post.imageUrl), fit: BoxFit.cover);
    }

    return broken();
  }
}

class _VoteIcon extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _VoteIcon({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(100),
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? cs.primary : Colors.transparent,
        ),
        child: Icon(
          icon,
          size: 16,
          color: active ? cs.onPrimary : cs.onSurfaceVariant,
        ),
      ),
    );
  }
}
