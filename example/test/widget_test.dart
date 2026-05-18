import 'package:flutter_test/flutter_test.dart';
import 'package:true_time_example/main.dart';

void main() {
  testWidgets('App renders without error', (tester) async {
    await tester.pumpWidget(const TrueTimeDemo());
    expect(find.text('TrueTime Demo'), findsOneWidget);
  });
}
