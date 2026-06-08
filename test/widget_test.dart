import 'package:des_app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App 启动显示到店速配', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: DesApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('案例筛选'), findsOneWidget);
  });
}
