import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import '../models/post.dart';
import 'photo_card.dart';

class MasonryFeed extends StatelessWidget {
  final List<Post> posts;
  const MasonryFeed({super.key, required this.posts});

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
