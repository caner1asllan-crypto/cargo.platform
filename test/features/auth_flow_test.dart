import 'package:cargo_mobile/core/theme/app_theme.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:cargo_mobile/data/mock/mock_backend_state.dart';
import 'package:cargo_mobile/features/auth/auth_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('auth flow recreates a signed-out repository session', (
    tester,
  ) async {
    final backend = MockBackendState();
    backend.setCurrentUser(null);
    final router = GoRouter(
      initialLocation: '/auth/phone',
      routes: [
        GoRoute(
          path: '/auth/phone',
          builder: (_, _) => const PhoneAuthScreen(),
        ),
        GoRoute(path: '/auth/otp', builder: (_, _) => const OtpScreen()),
        GoRoute(
          path: '/auth/profile',
          builder: (_, _) => const CreateProfileScreen(),
        ),
        GoRoute(
          path: '/map',
          builder: (_, _) => const Scaffold(body: Text('map-ready')),
        ),
      ],
    );
    addTearDown(() async {
      router.dispose();
      await backend.dispose();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [mockBackendStateProvider.overrideWithValue(backend)],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );

    await tester.tap(find.text('Doğrulama Kodu Gönder'));
    await tester.pumpAndSettle();
    expect(find.text('Kodu doğrulayın'), findsOneWidget);
    expect(find.text('Demo kod: $demoOtpCode'), findsOneWidget);

    await tester.tap(find.text('Doğrula'));
    await tester.pumpAndSettle();
    expect(find.text('Profilinizi oluşturun'), findsOneWidget);

    await tester.tap(find.text('CarGo’yu Keşfet'));
    await tester.pumpAndSettle();
    expect(find.text('map-ready'), findsOneWidget);
    expect(backend.currentUser, isNotNull);
    expect(backend.currentUser!.fullName, 'Caner Aslan');
    expect(backend.currentUser!.email, 'caner@cargo.demo');
    expect(
      backend.currentUser!.driverStatus,
      DriverStatus.verificationRequired,
    );
  });

  testWidgets('auth profile remains scrollable on a small keyboard viewport', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              viewInsets: EdgeInsets.only(bottom: 240),
              textScaler: TextScaler.linear(1.35),
            ),
            child: const CreateProfileScreen(),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    await tester.ensureVisible(find.text('CarGo’yu Keşfet'));
    await tester.pumpAndSettle();
    expect(find.text('CarGo’yu Keşfet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
