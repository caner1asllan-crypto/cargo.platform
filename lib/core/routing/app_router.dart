import 'package:cargo_mobile/app/app_config.dart';
import 'package:cargo_mobile/core/routing/cargo_shell.dart';
import 'package:cargo_mobile/features/auth/auth_screens.dart';
import 'package:cargo_mobile/features/booking/booking_screen.dart';
import 'package:cargo_mobile/features/booking/booking_success_screen.dart';
import 'package:cargo_mobile/features/map/map_screen.dart';
import 'package:cargo_mobile/features/onboarding/van_intro_screen.dart';
import 'package:cargo_mobile/features/onboarding/welcome_screen.dart';
import 'package:cargo_mobile/features/payment/payment_screen.dart';
import 'package:cargo_mobile/features/profile/favorites_screen.dart';
import 'package:cargo_mobile/features/profile/demo_mode_screen.dart';
import 'package:cargo_mobile/features/profile/profile_screen.dart';
import 'package:cargo_mobile/features/rental/active_rental_screen.dart';
import 'package:cargo_mobile/features/rental/end_rental_screen.dart';
import 'package:cargo_mobile/features/rental/rental_completed_screen.dart';
import 'package:cargo_mobile/features/rental/vehicle_access_screen.dart';
import 'package:cargo_mobile/features/reservations/reservations_screen.dart';
import 'package:cargo_mobile/features/splash/splash_screen.dart';
import 'package:cargo_mobile/features/support/support_center_screen.dart';
import 'package:cargo_mobile/features/vehicle/vehicle_detail_screen.dart';
import 'package:cargo_mobile/features/verification/trust_center_screen.dart';
import 'package:cargo_mobile/features/wallet/wallet_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/intro',
        builder: (context, state) => const VanIntroScreen(),
      ),
      GoRoute(
        path: '/welcome',
        pageBuilder: (_, state) => _fadePage(state, const WelcomeScreen()),
      ),
      GoRoute(
        path: '/auth/phone',
        pageBuilder: (_, state) => _slidePage(state, const PhoneAuthScreen()),
      ),
      GoRoute(
        path: '/auth/otp',
        pageBuilder: (_, state) => _slidePage(state, const OtpScreen()),
      ),
      GoRoute(
        path: '/auth/profile',
        pageBuilder: (_, state) =>
            _slidePage(state, const CreateProfileScreen()),
      ),
      ShellRoute(
        builder: (context, state, child) => CargoShell(child: child),
        routes: [
          GoRoute(
            path: '/map',
            pageBuilder: (_, state) =>
                NoTransitionPage(key: state.pageKey, child: const MapScreen()),
          ),
          GoRoute(
            path: '/reservations',
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: const ReservationsScreen(),
            ),
          ),
          GoRoute(
            path: '/wallet',
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: const WalletScreen(),
            ),
          ),
          GoRoute(
            path: '/profile',
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: const ProfileScreen(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/vehicle/:vehicleId',
        pageBuilder: (_, state) => _slidePage(
          state,
          VehicleDetailScreen(vehicleId: state.pathParameters['vehicleId']!),
        ),
      ),
      GoRoute(
        path: '/verification',
        pageBuilder: (_, state) => _slidePage(state, const TrustCenterScreen()),
      ),
      GoRoute(
        path: '/booking/:vehicleId',
        pageBuilder: (_, state) => _slidePage(
          state,
          BookingScreen(vehicleId: state.pathParameters['vehicleId']!),
        ),
      ),
      GoRoute(
        path: '/payment/:vehicleId/:packageId',
        pageBuilder: (_, state) => _slidePage(
          state,
          PaymentScreen(
            vehicleId: state.pathParameters['vehicleId']!,
            packageId: state.pathParameters['packageId']!,
            bookingId: state.uri.queryParameters['bookingId'],
          ),
        ),
      ),
      GoRoute(
        path: '/booking-success/:vehicleId',
        pageBuilder: (_, state) => _fadePage(
          state,
          BookingSuccessScreen(vehicleId: state.pathParameters['vehicleId']!),
        ),
      ),
      GoRoute(
        path: '/vehicle-access',
        pageBuilder: (_, state) =>
            _fadePage(state, const VehicleAccessScreen()),
      ),
      GoRoute(
        path: '/rental/active',
        pageBuilder: (_, state) => _fadePage(state, const ActiveRentalScreen()),
      ),
      GoRoute(
        path: '/rental/end',
        pageBuilder: (_, state) => _slidePage(state, const EndRentalScreen()),
      ),
      GoRoute(
        path: '/rental/completed',
        pageBuilder: (_, state) =>
            _fadePage(state, const RentalCompletedScreen()),
      ),
      GoRoute(
        path: '/favorites',
        pageBuilder: (_, state) => _slidePage(state, const FavoritesScreen()),
      ),
      if (AppConfig.demoMode)
        GoRoute(
          path: '/demo',
          pageBuilder: (_, state) => _slidePage(state, const DemoModeScreen()),
        ),
      GoRoute(
        path: '/support',
        pageBuilder: (_, state) =>
            _slidePage(state, const SupportCenterScreen()),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Sayfa bulunamadı')),
      body: Center(
        child: FilledButton(
          onPressed: () => context.go('/map'),
          child: const Text('Haritaya Dön'),
        ),
      ),
    ),
  );
});

CustomTransitionPage<void> _slidePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 310),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.04, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

CustomTransitionPage<void> _fadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 330),
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
  );
}
