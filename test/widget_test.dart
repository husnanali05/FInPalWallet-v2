import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gen_z_personal_finance_tracker/main.dart';
import 'package:gen_z_personal_finance_tracker/screens/hutang_piutang_screen.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    await initializeDateFormatting('id_ID', null);
    await initializeDateFormatting('en_US', null);

    SharedPreferences.setMockInitialValues({
      'finpal_app_language': 'en',
      'finpal_theme_dark': true,
    });
  });

  testWidgets('FinPal Wallet renders 4 navigation tabs cleanly without overflow errors',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 2.0;

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    expect(find.text('Budget'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('Fresh HutangPiutangScreen shows empty state without hardcoded dummy names (ERR-008)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 2.0;

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: HutangPiutangScreen(
          isDark: true,
          appLanguage: 'id',
          initialList: const [],
          onListChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Budi'), findsNothing);
    expect(find.text('Ani'), findsNothing);
    expect(find.text('Candra'), findsNothing);
  });
}
