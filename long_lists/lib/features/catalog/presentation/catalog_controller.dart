import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';

import '../data/movie_api.dart';
import '../data/movie_repository.dart';
import '../models/movie.dart';

enum CatalogFailure {
  connection('Не удалось подключиться к каталогу'),
  response('Сервер не смог загрузить каталог'),
  storage('Не удалось прочитать или сохранить каталог');

  const CatalogFailure(this.message);

  final String message;
}

class CatalogController extends ChangeNotifier {
  CatalogController(this._repository);

  final CatalogRepository _repository;

  List<Movie> movies = const [];
  int? _nextPage;
  bool isOpening = true;
  bool isRefreshing = false;
  bool isLoadingMore = false;
  bool isSavedCatalog = false;
  CatalogFailure? openFailure;
  CatalogFailure? refreshFailure;
  CatalogFailure? moreFailure;
  bool _disposed = false;

  bool get hasMore => _nextPage != null;

  Future<void> open() async {
    isOpening = true;
    openFailure = null;
    _notify();
    try {
      final cached = await _repository.readSavedCatalog();
      _apply(cached ?? await _repository.loadPage(1));
      isSavedCatalog = cached != null;
    } catch (error, stack) {
      openFailure = _failure(error, stack);
    } finally {
      isOpening = false;
      _notify();
    }
  }

  Future<void> refresh() async {
    if (isOpening || isLoadingMore || isRefreshing) return;
    isRefreshing = true;
    refreshFailure = null;
    _notify();
    try {
      _apply(await _repository.loadPage(1));
      moreFailure = null;
      isSavedCatalog = false;
    } catch (error, stack) {
      refreshFailure = _failure(error, stack);
    } finally {
      isRefreshing = false;
      _notify();
    }
  }

  Future<void> loadMore({bool retry = false}) async {
    final page = _nextPage;
    if (page == null ||
        isOpening ||
        isLoadingMore ||
        isRefreshing ||
        (!retry && (moreFailure != null || refreshFailure != null))) {
      return;
    }
    isLoadingMore = true;
    moreFailure = null;
    _notify();
    try {
      _apply(await _repository.loadPage(page));
      refreshFailure = null;
      isSavedCatalog = false;
    } catch (error, stack) {
      moreFailure = _failure(error, stack);
    } finally {
      isLoadingMore = false;
      _notify();
    }
  }

  void _apply(CachedCatalog catalog) {
    movies = List.unmodifiable(catalog.movies);
    _nextPage = catalog.nextPage;
  }

  CatalogFailure _failure(Object error, StackTrace stack) {
    if (error is DatabaseException) return CatalogFailure.storage;
    if (error is TimeoutException ||
        error is SocketException ||
        error is http.ClientException) {
      return CatalogFailure.connection;
    }
    if (error is MovieApiException ||
        error is FormatException ||
        error is TypeError) {
      return CatalogFailure.response;
    }
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
    return CatalogFailure.storage;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
