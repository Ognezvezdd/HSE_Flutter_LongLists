import 'package:flutter/material.dart';

class MoviePoster extends StatelessWidget {
  const MoviePoster({
    super.key,
    required this.asset,
    required this.width,
    this.radius = 8,
  });

  final String asset;
  final double width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        'assets/posters/$asset.jpg',
        width: width,
        height: width * 1.5,
        fit: BoxFit.cover,
        cacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).round(),
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => Container(
          width: width,
          height: width * 1.5,
          color: colors.surfaceContainerHigh,
          child: Icon(Icons.movie_outlined, color: colors.onSurfaceVariant),
        ),
      ),
    );
  }
}
