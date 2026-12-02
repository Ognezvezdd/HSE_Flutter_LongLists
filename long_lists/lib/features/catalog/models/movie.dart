class Movie {
  const Movie({
    required this.id,
    required this.title,
    required this.originalTitle,
    required this.year,
    required this.genre,
    required this.director,
    required this.synopsis,
    required this.poster,
  });

  factory Movie.fromJson(Map<String, Object?> json) => Movie(
    id: json['id'] as int,
    title: json['title'] as String,
    originalTitle: json['originalTitle'] as String,
    year: json['year'] as int,
    genre: json['genre'] as String,
    director: json['director'] as String,
    synopsis: json['synopsis'] as String,
    poster: json['poster'] as String,
  );

  final int id;
  final String title;
  final String originalTitle;
  final int year;
  final String genre;
  final String director;
  final String synopsis;
  final String poster;

  Map<String, Object> toJson() => {
    'id': id,
    'title': title,
    'originalTitle': originalTitle,
    'year': year,
    'genre': genre,
    'director': director,
    'synopsis': synopsis,
    'poster': poster,
  };
}

class MoviePage {
  const MoviePage({required this.movies, required this.nextPage});

  final List<Movie> movies;
  final int? nextPage;
}

class CachedCatalog {
  const CachedCatalog({required this.movies, required this.nextPage});

  final List<Movie> movies;
  final int? nextPage;
}
