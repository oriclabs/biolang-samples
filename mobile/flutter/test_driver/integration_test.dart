// For running the integration test in profile or release mode, where the
// engine and the samples run as compiled code (flutter test runs debug):
//
//   flutter drive --profile --driver=test_driver/integration_test.dart \
//       --target=integration_test/samples_test.dart -d <device>
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver();
