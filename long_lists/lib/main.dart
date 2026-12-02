import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app/kinolenta_app.dart';

const _configuredApi = String.fromEnvironment('MOVIE_API_URL');

void main() {
  final host = defaultTargetPlatform == TargetPlatform.android
      ? '10.0.2.2'
      : '127.0.0.1';
  final api = Uri.parse(
    _configuredApi.isEmpty ? 'http://$host:8000' : _configuredApi,
  );
  runApp(KinolentaApp(apiUrl: api));
}
