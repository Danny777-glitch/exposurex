import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../models/post.dart';

class PhotoCard extends StatefulWidget {
  final Post post;
  const PhotoCard({super.key, required this.post});

  @override
  State<PhotoCard> createState() => _PhotoCardState();
}

class _PhotoCardState extends State<PhotoCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;
  int _voteOffset = 0;
  bool _votedUp = false;
  bool _votedDown = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final totalVotes = widget.post.upvotes + _voteOffset;

    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        context.push('/post/${widget.post.id}', extra: widget.post);
      },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnim,
        builder: (ctx, child) => Transform.scale(
          scale: _scaleAnim.value,
          child: child,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: cs.shadow.withOpacity(0.06),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image
              AspectRatio(
                aspectRatio: 1 / widget.post.aspectRatio,
                child: CachedNetworkImage(
                  imageUrl: widget.post.imageUrl,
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
                    child: Icon(Icons.broken_image_rounded,
                        color: cs.onSurfaceVariant),
                  ),
                ),
              ),

              // Content
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.post.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Author
                    GestureDetector(
                      onTap: () {
                        context.push('/profile/${widget.post.username}');
                      },
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundImage: NetworkImage(widget.post.avatarUrl),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              widget.post.username,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Actions
                    Row(
                      children: [
                        // Votes
                        Container(
                          decoration: BoxDecoration(
                            color: cs.surfaceContainer,
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _VoteButton(
                                icon: Icons.keyboard_arrow_up_rounded,
                                active: _votedUp,
                                activeColor: cs.primary,
                                onTap: () => setState(() {
                                  if (_votedUp) {
                                    _voteOffset--;
                                    _votedUp = false;
                                  } else {
                                    _voteOffset += _votedDown ? 2 : 1;
                                    _votedUp = true;
                                    _votedDown = false;
                                  }
                                }),
                              ),
                              Text(
                                '$totalVotes',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: cs.onSurface,
                                ),
                              ),
                              _VoteButton(
                                icon: Icons.keyboard_arrow_down_rounded,
                                active: _votedDown,
                                activeColor: cs.error,
                                onTap: () => setState(() {
                                  if (_votedDown) {
                                    _voteOffset++;
                                    _votedDown = false;
                                  } else {
                                    _voteOffset -= _votedUp ? 2 : 1;
                                    _votedDown = true;
                                    _votedUp = false;
                                  }
                                }),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Comment count
                        Icon(Icons.chat_bubble_outline_rounded,
                            size: 14, color: cs.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(
                          '${widget.post.commentCount}',
                          style: TextStyle(
                              fontSize: 11, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VoteButton extends StatelessWidget {
  final IconData icon;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _VoteButton({
    required this.icon,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Icon(
          icon,
          size: 20,
          color: active
              ? activeColor
              : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
