import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawlie_app/core/api_config.dart';

void main() {
  final originalPlatform = debugDefaultTargetPlatformOverride;

  tearDown(() {
    debugDefaultTargetPlatformOverride = originalPlatform;
  });

  test('uses the Android emulator host on Android', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    expect(
      ApiConfig.baseUrl,
      'http://10.0.2.2/pawlie/pawlie_api',
    );
  });

  test('uses localhost on desktop platforms', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;

    expect(
      ApiConfig.baseUrl,
      'http://localhost/pawlie/pawlie_api',
    );
  });
}
