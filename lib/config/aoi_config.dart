import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String _productionUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get baseUrl {
    if (_productionUrl.isNotEmpty) {
      return _productionUrl;
    }

    if (kIsWeb) {
      return 'http://localhost:3000';
    }

    return 'http://10.0.2.2:3000';
  }
}
