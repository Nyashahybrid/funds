import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:funds/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://xawbmipvblawexpcuuoc.supabase.co',
      publishableKey: 'sb_publishable_e3_mKHidQ9_usWiZanygqw_JLmRKbPz',
    );
    await FinanceRepository.instance.init();
    await AppSettingsController.instance.init();
  });

  tearDownAll(() async {
    await FinanceRepository.instance.close();
  });

  testWidgets('Shows login page when signed out', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Login'), findsWidgets);
    expect(find.text('Create account'), findsOneWidget);
  });
}
