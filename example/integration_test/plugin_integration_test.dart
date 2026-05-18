import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:true_time/true_time.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('TrueTime is not synced before initialization', (_) async {
    expect(TrueTime.isSynced, isFalse);
  });
}
