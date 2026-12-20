import 'package:flutter_test/flutter_test.dart';
import 'package:my_project/config.dart';

void main() {
  // Tests run without --dart-define, so this checks the "missing env.json" path.
  test('assertConfigured explains how to fix missing values', () {
    expect(
      Config.assertConfigured,
      throwsA(
        isA<ConfigurationException>().having(
          (e) => e.message,
          'message',
          contains('--dart-define-from-file=env.json'),
        ),
      ),
    );
  });
}
