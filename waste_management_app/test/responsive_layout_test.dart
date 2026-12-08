import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waste_management_app/main.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const LagosWasteApp());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('portrait layout exposes the simulation testbed', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Sim Testbed'), findsOneWidget);
    await tester.tap(find.text('Sim Testbed'));
    await tester.pump();

    expect(find.text('Simulation Configuration'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide layout keeps all three workspaces visible', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester);

    expect(find.text('Mobile • Reporter'), findsOneWidget);
    expect(find.text('Mobile • PSP Contractor'), findsOneWidget);
    expect(find.text('Web • Supervisor & Sim Testbed'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
