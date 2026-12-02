import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  timeout: const Duration(minutes: 2),
  responseDataCallback: (data) async {
    if (data != null) {
      await writeResponseData(
        data,
        testOutputFilename: 'catalog_frame_timings',
      );
    }
  },
);
