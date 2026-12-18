import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_crack_detection/providers/analysis_provider.dart';
import 'package:smart_crack_detection/screens/home_screen.dart';
import 'package:smart_crack_detection/screens/settings_screen.dart';

void main() {
  testWidgets('HomeScreen renders Arabic RTL actions and guide', (tester) async {
    await tester.pumpWidget(_testApp(const HomeScreen()));

    expect(find.text('التقاط صورة بالكاميرا'), findsOneWidget);
    expect(find.text('اختيار صورة من المعرض'), findsOneWidget);
    expect(find.text('طريقة استخدام التطبيق'), findsOneWidget);
  });

  testWidgets('Home and settings text fit a narrow phone screen', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_testApp(const HomeScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_testApp(const SettingsScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

Widget _testApp(Widget home) {
  return ChangeNotifierProvider(
    create: (_) => AnalysisProvider(),
    child: MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    ),
  );
}
