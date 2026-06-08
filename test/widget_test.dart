import 'package:des_app/app.dart';
import 'package:des_app/domain/catalog/material_catalog.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    dotenv.testLoad(fileInput: 'SUPABASE_URL=\nSUPABASE_ANON_KEY=\n');
    await MaterialCatalog.loadFromAssets();
  });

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
