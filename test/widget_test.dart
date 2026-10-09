import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terron/main.dart';
import 'package:terron/core/state/terron_state.dart';

void main() {
  testWidgets('TERRON app renders on standard phone (390x844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const TerronApp());
    expect(find.byType(TerronApp), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('TERRON app renders on narrow screen (320x568) without pixel overflow', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320 * 2, 568 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const TerronApp());
    expect(find.byType(TerronApp), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('TERRON app renders on tablet view (800x1280)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800 * 2, 1280 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const TerronApp());
    expect(find.byType(TerronApp), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('TerronState handles demo data, authentication, and farm calculations', (WidgetTester tester) async {
    final state = TerronState.instance;
    expect(state.farms.isNotEmpty, isTrue);
    expect(state.batches.isNotEmpty, isTrue);

    // Test farm stats
    expect(state.farms.length, greaterThan(0));
    expect(state.totalAreaHa, greaterThan(0));
    expect(state.totalCarbonOffsetTons, greaterThan(0));

    // Test user profile switching
    state.setUserProfile(name: 'Inspector Jane', email: 'jane@eudr.eu', role: 'EUDR Lead Inspector');
    expect(state.userName, 'Inspector Jane');
    expect(state.userEmail, 'jane@eudr.eu');
    expect(state.userRole, 'EUDR Lead Inspector');
  });
}
