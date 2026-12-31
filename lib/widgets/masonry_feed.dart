import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import '../models/post.dart';
import 'photo_card.dart';

class MasonryFeed extends StatelessWidget {
  final List<Post> posts;
  final bool singleColumn;

  const MasonryFeed({
    super.key,
    required this.posts,
    this.singleColumn = false,
  });

  @override
  Widget build(BuildContext context) {
    if (singleColumn) {
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 108),
        sliver: SliverList.separated(
          itemCount: posts.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (context, index) => PhotoCard(
            post: posts[index],
            singleColumn: true,
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 108),
      sliver: SliverMasonryGrid.count(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childCount: posts.length,
        itemBuilder: (context, index) => PhotoCard(post: posts[index]),
      ),
    );
  }
}
