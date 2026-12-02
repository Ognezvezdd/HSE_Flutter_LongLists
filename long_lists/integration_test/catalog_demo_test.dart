import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:long_lists/app/kinolenta_app.dart';
import 'package:long_lists/features/catalog/presentation/catalog_controller.dart';
import 'package:long_lists/features/catalog/presentation/catalog_screen.dart';
import 'package:long_lists/features/catalog/presentation/movie_details_screen.dart';
import 'package:sqflite/sqflite.dart';

const _offline = bool.fromEnvironment('DEMO_OFFLINE');
const _apiUrl = String.fromEnvironment(
  'MOVIE_API_URL',
  defaultValue: 'http://127.0.0.1:8000',
);
const _databaseName = 'kinolenta-integration.sqlite';
const _listKey = ValueKey('catalog-list');
const _pageSize = 8;
const _catalogSize = 40;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    _offline
        ? 'Reopen films after a process restart'
        : 'Scroll and load all five pages',
    (tester) async {
      if (!_offline) {
        await deleteDatabase('${await getDatabasesPath()}/$_databaseName');
      }
      await tester.pumpWidget(
        KinolentaApp(apiUrl: Uri.parse(_apiUrl), databaseName: _databaseName),
      );
      final controller = tester
          .widget<CatalogScreen>(find.byType(CatalogScreen))
          .controller;
      await _waitUntil(tester, () => !controller.isOpening);
      expect(controller.openFailure, isNull);

      if (_offline) {
        expect(controller.isSavedCatalog, isTrue);
        expect(controller.movies, hasLength(_catalogSize));
        await tester.tap(find.byKey(const ValueKey('refresh-catalog')));
        await _waitUntil(tester, () => controller.refreshFailure != null);
        expect(controller.refreshFailure, CatalogFailure.connection);
        expect(controller.movies, hasLength(_catalogSize));

        for (final (id, title) in [
          (1, 'Интерстеллар'),
          (40, 'Кабинет доктора Калигари'),
        ]) {
          final movie = find.byKey(ValueKey('movie-$id')).hitTestable();
          await tester.scrollUntilVisible(movie, 230, scrollable: _scrollable);
          await tester.pumpAndSettle();
          expect(movie, findsOneWidget);
          await tester.tap(movie);
          await tester.pumpAndSettle();
          final details = find.byType(MovieDetailsScreen);
          expect(details, findsOneWidget);
          expect(
            find.descendant(of: details, matching: find.text(title)),
            findsOneWidget,
          );
          expect(find.byKey(const ValueKey('movie-synopsis')), findsOneWidget);
          final poster = find.descendant(
            of: details,
            matching: find.byType(RawImage),
          );
          await _waitUntil(
            tester,
            () =>
                poster.evaluate().isNotEmpty &&
                tester.widget<RawImage>(poster).image != null,
          );
          Navigator.of(tester.element(details)).pop();
          await tester.pumpAndSettle();
        }
        return;
      }

      expect(controller.movies, hasLength(_pageSize));
      final timings = <FrameTiming>[];
      final scheduler = SchedulerBinding.instance;
      scheduler.addTimingsCallback(timings.addAll);
      try {
        for (
          var total = 2 * _pageSize;
          total <= _catalogSize;
          total += _pageSize
        ) {
          for (
            var attempt = 0;
            attempt < 12 && controller.movies.length < total;
            attempt++
          ) {
            await tester.drag(find.byKey(_listKey), const Offset(0, -235));
            await tester.pump(const Duration(milliseconds: 35));
            if (controller.isLoadingMore) {
              await _waitUntil(tester, () => !controller.isLoadingMore);
            }
            expect(controller.moreFailure, isNull);
          }
          expect(controller.movies, hasLength(total));
        }

        // Real pointer movement and ballistic scrolling on the live window.
        for (final direction in [-1, 1, -1, 1]) {
          await tester.fling(
            find.byKey(_listKey),
            Offset(0, 360 * direction.toDouble()),
            1900,
          );
          await tester.pumpAndSettle();
        }
        // The engine delivers timings in batches.
        await tester.pump(const Duration(milliseconds: 1100));
      } finally {
        scheduler.removeTimingsCallback(timings.addAll);
      }

      expect(controller.hasMore, isFalse);
      expect(
        controller.movies.map((movie) => movie.id).toSet(),
        hasLength(_catalogSize),
      );
      expect(timings, isNotEmpty);
      final display = tester.view.display;
      binding.reportData = {
        'catalog_size': _catalogSize,
        'page_size': _pageSize,
        'refresh_rate_hz': display.refreshRate,
        'viewport_logical_px': {
          'width':
              tester.view.physicalSize.width / tester.view.devicePixelRatio,
          'height':
              tester.view.physicalSize.height / tester.view.devicePixelRatio,
        },
        'frames': [
          for (final frame in timings)
            {
              'number': frame.frameNumber,
              'build_us': frame.buildDuration.inMicroseconds,
              'raster_us': frame.rasterDuration.inMicroseconds,
              'total_span_us': frame.totalSpan.inMicroseconds,
            },
        ],
      };
    },
  );
}

Finder get _scrollable => find.descendant(
  of: find.byKey(_listKey),
  matching: find.byType(Scrollable),
);

Future<void> _waitUntil(WidgetTester tester, bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 9));
  while (!condition() && DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 40));
  }
  expect(
    condition(),
    isTrue,
    reason: 'The expected catalog state must be reached',
  );
  await tester.pump();
}
