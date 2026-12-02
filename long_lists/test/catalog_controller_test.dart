import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:long_lists/features/catalog/data/movie_repository.dart';
import 'package:long_lists/features/catalog/models/movie.dart';
import 'package:long_lists/features/catalog/presentation/catalog_controller.dart';

const firstMovie = Movie(
  id: 1,
  title: 'Интерстеллар',
  originalTitle: 'Interstellar',
  year: 2014,
  genre: 'Фантастика',
  director: 'Кристофер Нолан',
  synopsis: 'Поиск нового дома для человечества.',
  poster: 'interstellar',
);
const secondMovie = Movie(
  id: 2,
  title: 'Прибытие',
  originalTitle: 'Arrival',
  year: 2016,
  genre: 'Фантастика',
  director: 'Дени Вильнёв',
  synopsis: 'Лингвист ищет общий язык с пришельцами.',
  poster: 'arrival',
);
const firstPage = CachedCatalog(movies: [firstMovie], nextPage: 2);
const lastPage = CachedCatalog(
  movies: [firstMovie, secondMovie],
  nextPage: null,
);

void main() {
  test('warm start restores the snapshot without requesting the API', () async {
    final repository = FakeRepository()..cached = lastPage;
    final controller = CatalogController(repository);
    addTearDown(controller.dispose);

    await controller.open();

    expect(controller.isSavedCatalog, isTrue);
    expect(controller.hasMore, isFalse);
    expect(controller.movies, [firstMovie, secondMovie]);
    expect(repository.requests, isEmpty);
  });

  test(
    'pagination deduplicates in-flight requests and retries the same page',
    () async {
      final repository = FakeRepository();
      final pendingPage = Completer<CachedCatalog>();
      repository.fetch = (page) =>
          page == 1 ? Future.value(firstPage) : pendingPage.future;
      final controller = CatalogController(repository);
      addTearDown(controller.dispose);

      await controller.open();
      final request = controller.loadMore();
      await controller.loadMore();
      expect(repository.requests, [1, 2]);
      pendingPage.completeError(const SocketException('No connection'));
      await request;
      await controller.loadMore();

      expect(controller.movies, [firstMovie]);
      expect(controller.moreFailure, CatalogFailure.connection);
      expect(repository.requests, [1, 2]);

      repository.fetch = (_) async => lastPage;
      await controller.loadMore(retry: true);
      await controller.loadMore();

      expect(controller.movies, [firstMovie, secondMovie]);
      expect(controller.moreFailure, isNull);
      expect(repository.requests, [1, 2, 2]);
    },
  );

  test(
    'failed refresh keeps the cache and successful refresh resets pagination',
    () async {
      final repository = FakeRepository()
        ..cached = lastPage
        ..fetch = (_) async => throw const SocketException('No connection');
      final controller = CatalogController(repository);
      addTearDown(controller.dispose);

      await controller.open();
      await controller.refresh();
      expect(controller.movies, lastPage.movies);
      expect(controller.refreshFailure, CatalogFailure.connection);
      expect(controller.hasMore, isFalse);

      repository.fetch = (_) async => firstPage;
      await controller.refresh();
      expect(controller.movies, firstPage.movies);
      expect(controller.refreshFailure, isNull);
      expect(controller.hasMore, isTrue);
      expect(repository.requests, [1, 1]);
    },
  );
}

class FakeRepository implements CatalogRepository {
  CachedCatalog? cached;
  final requests = <int>[];
  Future<CachedCatalog> Function(int) fetch = (_) async => firstPage;

  @override
  Future<CachedCatalog?> readSavedCatalog() async => cached;

  @override
  Future<CachedCatalog> loadPage(int page) {
    requests.add(page);
    return fetch(page);
  }
}
