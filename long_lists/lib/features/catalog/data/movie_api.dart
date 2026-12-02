import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/movie.dart';

class MovieApi {
  MovieApi(this.baseUrl, this.client);

  final Uri baseUrl;
  final http.Client client;

  Future<MoviePage> fetchPage(int page) async {
    final url = baseUrl.replace(
      path: '${baseUrl.path.replaceFirst(RegExp(r'/+$'), '')}/movies',
      queryParameters: {'page': '$page'},
    );
    final abort = Completer<void>();
    final request = http.AbortableRequest(
      'GET',
      url,
      abortTrigger: abort.future,
    );
    final response = await client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(
          const Duration(seconds: 5),
          onTimeout: () {
            abort.complete();
            throw TimeoutException('Movie API did not respond');
          },
        );

    if (response.statusCode != 200) {
      throw const MovieApiException();
    }

    final json =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, Object?>;
    final nextPage = json['nextPage'] as int?;
    final items = json['movies'] as List<Object?>;
    if (json['page'] != page ||
        (nextPage != null && (nextPage != page + 1 || items.isEmpty))) {
      throw const FormatException('Invalid pagination metadata');
    }
    return MoviePage(
      movies: items
          .map((item) => Movie.fromJson(item as Map<String, Object?>))
          .toList(growable: false),
      nextPage: nextPage,
    );
  }
}

class MovieApiException implements Exception {
  const MovieApiException();
}
