import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:muallim_group/app.dart';
import 'package:muallim_group/data/auth/auth_notifier.dart';
import 'package:muallim_group/data/mock/app_state.dart';
import 'package:muallim_group/data/models/auth_models.dart';
import 'package:muallim_group/data/repositories/auth_repository.dart';
import 'package:muallim_group/data/services/session_store.dart';

import 'helpers/test_data.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('App renders upgraded splash and navigates to setup on first run', (WidgetTester tester) async {
    final harness = await tester.runAsync(() => TestHarness.create());
    if (harness == null) fail('TestHarness.create() returned null');
    addTearDown(() => tester.runAsync(() => harness.dispose()));

    final authRepository = AuthRepository(
      database: harness.database,
      sessionStore: MemorySessionStore(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appRepositoryProvider.overrideWithValue(harness.repository),
          authRepositoryProvider.overrideWithValue(authRepository),
          initialAppStateProvider.overrideWithValue(harness.state),
          initialAuthStateProvider.overrideWithValue(const AuthState(needsSetup: true)),
        ],
        child: const MuallimGroupApp(),
      ),
    );

    expect(find.text('MUALLIM GROUP'), findsOneWidget);
    expect(find.text('Muallim Systems'), findsOneWidget);
    expect(find.text('Muallim Trading'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.textContaining('Create'), findsWidgets);
  });

  testWidgets('Login screen displays portal dropdown and signs into Personal Dashboard', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final harness = await tester.runAsync(() => TestHarness.create());
    if (harness == null) fail('TestHarness.create() returned null');
    addTearDown(() => tester.runAsync(() => harness.dispose()));

    final authRepository = AuthRepository(
      database: harness.database,
      sessionStore: MemorySessionStore(),
    );
    await tester.runAsync(
      () => authRepository.completeSetup(
        name: 'Owner',
        email: 'owner@example.com',
        password: 'Password123',
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appRepositoryProvider.overrideWithValue(harness.repository),
          authRepositoryProvider.overrideWithValue(authRepository),
          initialAppStateProvider.overrideWithValue(harness.state),
          initialAuthStateProvider.overrideWithValue(
            const AuthState(
              needsSetup: false,
              isAuthenticated: false,
              ownerName: 'Owner',
              ownerEmail: 'owner@example.com',
            ),
          ),
        ],
        child: const MuallimGroupApp(),
      ),
    );

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Select Dashboard'), findsOneWidget);
    expect(find.text('Personal'), findsWidgets);

    await tester.enterText(find.byType(TextFormField).last, 'Password123');
    await tester.tap(find.text('Login to Personal'));
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 100));
      if (find.text('Your wealth, in one view').evaluate().isNotEmpty) break;
    }

    expect(find.text('Your wealth, in one view'), findsOneWidget);
    expect(find.text('Total tax'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('File Uploads & Table Scanner'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('File Uploads & Table Scanner'), findsOneWidget);
  });
}
