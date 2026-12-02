import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'catalog_controller.dart';
import 'movie_details_screen.dart';
import 'widgets/movie_tile.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, required this.controller});

  final CatalogController controller;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  late final _scroll = ScrollController()..addListener(_onScroll);

  CatalogController get _catalog => widget.controller;

  void _onScroll() {
    final position = _scroll.position;
    if (position.hasContentDimensions &&
        position.pixels > position.minScrollExtent &&
        position.extentAfter <=
            math.min(position.viewportDimension * 0.75, 560)) {
      unawaited(_catalog.loadMore());
    }
  }

  Future<void> _refresh() async {
    await _catalog.refresh();
    if (mounted &&
        _scroll.hasClients &&
        _catalog.refreshFailure == null &&
        !_catalog.isLoadingMore) {
      _scroll.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: _catalog,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          titleSpacing: 20,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.movie_filter_outlined,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 10),
              const Flexible(
                child: Text('Кинолента', overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          actions: [
            if (_catalog.movies.isNotEmpty)
              IconButton(
                key: const ValueKey('refresh-catalog'),
                tooltip: 'Обновить каталог',
                onPressed:
                    _catalog.isOpening ||
                        _catalog.isLoadingMore ||
                        _catalog.isRefreshing
                    ? null
                    : _refresh,
                icon: const Icon(Icons.refresh),
              ),
            const SizedBox(width: 10),
          ],
          bottom: _catalog.isRefreshing
              ? const PreferredSize(
                  preferredSize: Size.fromHeight(2),
                  child: LinearProgressIndicator(minHeight: 2),
                )
              : null,
        ),
        body: _body(context),
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_catalog.isOpening) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_catalog.openFailure case final failure?) {
      return _EmptyCatalog(
        title: failure.message,
        message: 'Сохранённых фильмов пока нет.',
        action: _catalog.open,
      );
    }
    if (_catalog.movies.isEmpty) {
      return _EmptyCatalog(
        title: 'В каталоге пока нет фильмов',
        message: 'Обновите каталог, чтобы проверить новые фильмы.',
        action: _catalog.refresh,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = math.max(
          16.0,
          (constraints.maxWidth - 852) / 2,
        );
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            key: const ValueKey('catalog-list'),
            controller: _scroll,
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              4,
              horizontalPadding,
              28,
            ),
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: _catalog.movies.length + 2,
            itemBuilder: (context, index) {
              if (index == 0) return _header(context);
              if (index == _catalog.movies.length + 1) return _footer(context);
              final movie = _catalog.movies[index - 1];
              return Padding(
                key: ValueKey('movie-${movie.id}'),
                padding: const EdgeInsets.only(bottom: 10),
                child: MovieTile(
                  movie: movie,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MovieDetailsScreen(movie: movie),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _header(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 12, 2, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Фильмы',
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _catalog.isSavedCatalog
                ? 'Из кэша · ${_catalog.movies.length}'
                : 'Загружено · ${_catalog.movies.length}',
            key: const ValueKey('catalog-count'),
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (_catalog.refreshFailure case final failure?) ...[
            const SizedBox(height: 12),
            Text(
              '${failure.message}. Сохранённые фильмы доступны.',
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
        ],
      ),
    );
  }

  Widget _footer(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (_catalog.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(14),
        child: Column(
          children: [
            SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(height: 10),
            Text('Загружаем следующую страницу'),
          ],
        ),
      );
    }
    if (_catalog.moreFailure case final failure?) {
      return Column(
        children: [
          Text(
            failure.message,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.error),
          ),
          TextButton(
            key: const ValueKey('retry-page'),
            onPressed: () => _catalog.loadMore(retry: true),
            child: const Text('Повторить'),
          ),
        ],
      );
    }
    if (_catalog.hasMore) {
      return Center(
        child: TextButton(
          onPressed: _catalog.isRefreshing
              ? null
              : () => _catalog.loadMore(retry: true),
          child: const Text('Загрузить ещё'),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Text(
        'Все фильмы загружены',
        textAlign: TextAlign.center,
        style: TextStyle(color: colors.onSurfaceVariant),
      ),
    );
  }
}

class _EmptyCatalog extends StatelessWidget {
  const _EmptyCatalog({
    required this.title,
    required this.message,
    required this.action,
  });

  final String title;
  final String message;
  final Future<void> Function() action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.movie_outlined,
              size: 36,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: action,
              child: const Text('Повторить загрузку'),
            ),
          ],
        ),
      ),
    );
  }
}
