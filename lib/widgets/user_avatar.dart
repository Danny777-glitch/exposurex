import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/profile.dart';

class UserAvatar extends StatelessWidget {
  final String avatarUrl;
  final String username;
  final double radius;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const UserAvatar({
    super.key,
    required this.avatarUrl,
    required this.username,
    this.radius = 16,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cleanUrl = sanitizeAvatarUrl(avatarUrl);

    Widget fallback() => Container(
          width: radius * 2,
          height: radius * 2,
          decoration: BoxDecoration(
            color: cs.surfaceContainer,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.person_rounded,
            size: radius * 1.15,
            color: cs.onSurfaceVariant,
          ),
        );

    final avatar = cleanUrl.isNotEmpty
        ? ClipOval(
            child: CachedNetworkImage(
              imageUrl: cleanUrl,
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

    if (onTap == null && onLongPress == null) return framed;
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: framed,
    );
  }
}
