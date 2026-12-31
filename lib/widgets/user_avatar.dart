import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../theme/app_theme.dart';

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
    final letter = username.trim().isNotEmpty
        ? username.trim()[0].toUpperCase()
        : 'U';

    final hasValidHttpUrl = avatarUrl.trim().isNotEmpty &&
        (avatarUrl.startsWith('http://') || avatarUrl.startsWith('https://'));

    Widget fallback() => Container(
          width: radius * 2,
          height: radius * 2,
          decoration: BoxDecoration(
            color: cs.primary,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            letter,
            style: AppTheme.mono(
              size: radius * 0.85,
              weight: FontWeight.w700,
              color: cs.onPrimary,
              letterSpacing: 0,
            ),
          ),
        );

    final avatar = hasValidHttpUrl
        ? ClipOval(
            child: CachedNetworkImage(
              imageUrl: avatarUrl,
              width: radius * 2,
              height: radius * 2,
              fit: BoxFit.cover,
              placeholder: (_, __) => fallback(),
              errorWidget: (_, __, ___) => fallback(),
            ),
          )
        : fallback();

    final framed = Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: cs.outline, width: 1),
      ),
      child: avatar,
    );

    if (onTap == null) return framed;
    return GestureDetector(onTap: onTap, child: framed);
  }
}
