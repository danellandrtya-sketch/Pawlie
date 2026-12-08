import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String _baseUrlOverride = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_baseUrlOverride.isNotEmpty) {
      return _baseUrlOverride;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2/pawlie/pawlie_api';
    }

    return 'http://localhost/pawlie/pawlie_api';
  }
}
