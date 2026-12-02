import 'package:sqflite/sqflite.dart';

import '../models/movie.dart';

class MovieDatabase {
  MovieDatabase(this.filename);

  final String filename;
  Future<Database>? _opening;

  Future<Database> get _database => _opening ??= _open();

  Future<Database> _open() async {
    try {
      final directory = await getDatabasesPath();
      return await openDatabase(
        '$directory/$filename',
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE movies (
              id INTEGER PRIMARY KEY,
              position INTEGER NOT NULL,
              title TEXT NOT NULL,
              originalTitle TEXT NOT NULL,
              year INTEGER NOT NULL,
              genre TEXT NOT NULL,
              director TEXT NOT NULL,
              synopsis TEXT NOT NULL,
              poster TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE catalog_state (
              singleton INTEGER PRIMARY KEY CHECK (singleton = 1),
              nextPage INTEGER
            )
          ''');
        },
      );
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  Future<CachedCatalog?> read() async {
    final db = await _database;
    return db.transaction((transaction) async {
      final state = await transaction.query('catalog_state');
      if (state.isEmpty) return null;
      final rows = await transaction.query('movies', orderBy: 'position');
      return CachedCatalog(
        movies: rows.map(Movie.fromJson).toList(growable: false),
        nextPage: state.single['nextPage'] as int?,
      );
    });
  }

  Future<void> savePage(MoviePage page, {required bool replace}) async {
    final db = await _database;
    await db.transaction((transaction) async {
      if (replace) await transaction.delete('movies');

      final lastPosition = Sqflite.firstIntValue(
        await transaction.rawQuery(
          'SELECT COALESCE(MAX(position), -1) FROM movies',
        ),
      )!;
      final batch = transaction.batch();
      for (final (index, movie) in page.movies.indexed) {
        batch.insert('movies', {
          ...movie.toJson(),
          'position': lastPosition + index + 1,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      batch.insert('catalog_state', {
        'singleton': 1,
        'nextPage': page.nextPage,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await batch.commit(noResult: true);
    });
  }

  Future<void> close() async {
    final opening = _opening;
    _opening = null;
    if (opening != null) await (await opening).close();
  }
}
