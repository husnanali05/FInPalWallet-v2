import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:gen_z_personal_finance_tracker/main.dart';

void main() {
  setUp(() async {
    // Initialize date formatting locales
    await initializeDateFormatting('id_ID', null);
    await initializeDateFormatting('en_US', null);

    // Initialize mock SharedPreferences values for tests
    SharedPreferences.setMockInitialValues({
      'finpal_app_language': 'en',
      'finpal_theme_dark': true,
    });
  });

  testWidgets('FinPal Wallet smoke test and screen loading', (WidgetTester tester) async {
    // Ignore overflow errors caused by test font fallback rendering differences
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      final String description = details.toString();
      if (description.contains('overflowed')) {
        return;
      }
      originalOnError?.call(details);
    };

    // Set a phone screen size
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 2.0;

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      FlutterError.onError = originalOnError;
    });

    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Verify navigation elements exist
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    expect(find.text('Budget'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
