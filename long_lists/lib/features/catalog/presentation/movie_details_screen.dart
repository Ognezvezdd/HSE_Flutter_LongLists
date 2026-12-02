import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/movie.dart';
import 'widgets/movie_poster.dart';

class MovieDetailsScreen extends StatelessWidget {
  const MovieDetailsScreen({super.key, required this.movie});

  final Movie movie;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final description = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${movie.year}  ·  ${movie.genre}',
          style: theme.textTheme.labelLarge?.copyWith(color: colors.primary),
        ),
        const SizedBox(height: 10),
        Text(
          movie.title,
          style: theme.textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        if (movie.originalTitle != movie.title) ...[
          const SizedBox(height: 4),
          Text(
            movie.originalTitle,
            style: TextStyle(color: colors.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: 22),
        Text('Режиссёр', style: TextStyle(color: colors.onSurfaceVariant)),
        Text(movie.director, style: theme.textTheme.titleMedium),
        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 10),
        Text('О фильме', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          movie.synopsis,
          key: const ValueKey('movie-synopsis'),
          style: theme.textTheme.bodyLarge?.copyWith(height: 1.55),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('О фильме')),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 600) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MoviePoster(
                          asset: movie.poster,
                          width: 224,
                          radius: 16,
                        ),
                        const SizedBox(width: 28),
                        Expanded(child: description),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: MoviePoster(
                          asset: movie.poster,
                          width: math.min(constraints.maxWidth * 0.6, 212),
                          radius: 16,
                        ),
                      ),
                      const SizedBox(height: 20),
                      description,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
