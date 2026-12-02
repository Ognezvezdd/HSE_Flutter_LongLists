import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../features/catalog/data/movie_api.dart';
import '../features/catalog/data/movie_database.dart';
import '../features/catalog/data/movie_repository.dart';
import '../features/catalog/presentation/catalog_controller.dart';
import '../features/catalog/presentation/catalog_screen.dart';

class KinolentaApp extends StatefulWidget {
  const KinolentaApp({
    super.key,
    required this.apiUrl,
    this.databaseName = 'kinolenta.sqlite',
  });

  final Uri apiUrl;
  final String databaseName;

  @override
  State<KinolentaApp> createState() => _KinolentaAppState();
}

class _KinolentaAppState extends State<KinolentaApp> {
  late final _client = http.Client();
  late final _database = MovieDatabase(widget.databaseName);
  late final _controller = CatalogController(
    MovieRepository(MovieApi(widget.apiUrl, _client), _database),
  );

  @override
  void initState() {
    super.initState();
    unawaited(_controller.open());
  }

  @override
  void dispose() {
    _controller.dispose();
    _client.close();
    unawaited(_database.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors =
        ColorScheme.fromSeed(
          seedColor: const Color(0xFFF9BD76),
          brightness: Brightness.dark,
        ).copyWith(
          surface: const Color(0xFF151417),
          surfaceContainer: const Color(0xFF201E23),
          onSurface: const Color(0xFFF6F0EB),
          onSurfaceVariant: const Color(0xFFBDB5B6),
          primary: const Color(0xFFFFC786),
          outlineVariant: const Color(0xFF3B353A),
        );

    return MaterialApp(
      title: 'Кинолента',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: colors,
        scaffoldBackgroundColor: colors.surface,
        appBarTheme: AppBarTheme(
          backgroundColor: colors.surface,
          foregroundColor: colors.onSurface,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      home: CatalogScreen(controller: _controller),
    );
  }
}
