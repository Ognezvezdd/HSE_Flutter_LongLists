import '../models/movie.dart';
import 'movie_api.dart';
import 'movie_database.dart';

abstract interface class CatalogRepository {
  Future<CachedCatalog?> readSavedCatalog();
  Future<CachedCatalog> loadPage(int page);
}

class MovieRepository implements CatalogRepository {
  MovieRepository(this.api, this.database);

  final MovieApi api;
  final MovieDatabase database;

  @override
  Future<CachedCatalog?> readSavedCatalog() => database.read();

  @override
  Future<CachedCatalog> loadPage(int page) async {
    final result = await api.fetchPage(page);
    await database.savePage(result, replace: page == 1);
    return (await database.read())!;
  }
}
