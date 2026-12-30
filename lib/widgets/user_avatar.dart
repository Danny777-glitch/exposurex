import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class UserAvatar extends StatelessWidget {
  final String avatarUrl;
  final String username;
  final double radius;
  final VoidCallback? onTap;

  const UserAvatar({
    super.key,
    required this.avatarUrl,
    required this.username,
    this.radius = 16,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final initial = username.trim().isNotEmpty
        ? username.trim()[0].toUpperCase()
        : 'U';

    Widget avatar;

    final hasValidHttpUrl = avatarUrl.trim().isNotEmpty &&
        (avatarUrl.startsWith('http://') || avatarUrl.startsWith('https://')) &&
        !avatarUrl.contains('pravatar.cc');

    if (hasValidHttpUrl) {
      avatar = CircleAvatar(
        radius: radius,
        backgroundColor: cs.primaryContainer,
        child: ClipOval(
          child: CachedNetworkImage(
            imageUrl: avatarUrl,
            width: radius * 2,
            height: radius * 2,
            fit: BoxFit.cover,
            placeholder: (ctx, url) => Container(
              color: cs.primaryContainer,
              child: Center(
                child: Text(
                  initial,
                  style: TextStyle(
                    color: cs.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                    fontSize: radius * 0.9,
                  ),
                ),
              ),
            ),
            errorWidget: (ctx, url, e) => _InitialsAvatar(
              initial: initial,
              username: username,
              radius: radius,
            ),
          ),
        ),
      );
    } else {
      avatar = _InitialsAvatar(
        initial: initial,
        username: username,
        radius: radius,
      );
    }

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        child: avatar,
      );
    }
    return avatar;
  }
}

class _InitialsAvatar extends StatelessWidget {
  final String initial;
  final String username;
  final double radius;

  const _InitialsAvatar({
    required this.initial,
    required this.username,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hash = username.codeUnits.fold(0, (a, b) => a + b);
    final palette = [
      cs.primary,
      cs.secondary,
      cs.tertiary,
      Colors.indigo,
      Colors.teal,
      Colors.deepOrange,
      Colors.purple,
    ];
    final bg = palette[hash % palette.length];

    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: radius * 0.9,
        ),
      ),
    );
  }
}
