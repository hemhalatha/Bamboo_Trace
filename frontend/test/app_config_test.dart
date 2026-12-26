import 'package:bambootrace/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('web API follows the page origin and ignores Flutter routes', () {
    expect(
      AppConfig.resolveWebApi(
        '/api',
        Uri.parse('https://app.example:8443/#/login'),
      ),
      'https://app.example:8443/api',
    );
    expect(
      AppConfig.resolveWebApi('https://api.example', Uri.base),
      'https://api.example',
    );
  });
}
