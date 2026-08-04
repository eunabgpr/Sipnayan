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
      return 'https://sipnayan-backend-production.up.railway.app';
    }

    return 'https://sipnayan-backend-production.up.railway.app';
  }
}
