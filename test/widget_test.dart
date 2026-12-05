import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muallim_group/app.dart';

void main() {
  testWidgets('App renders', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: MuallimGroupApp()));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Muallim Group'), findsWidgets);
  });
}
