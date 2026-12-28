import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_apt/app/main_shell.dart';
import 'package:flutter_apt/features/apartments/presentation/apartment_detail_screen.dart';
import 'package:flutter_apt/features/apartments/presentation/apartments_screen.dart';
import 'package:flutter_apt/features/auth/presentation/auth_provider.dart';
import 'package:flutter_apt/features/auth/presentation/login_screen.dart';
import 'package:flutter_apt/features/auth/presentation/splash_screen.dart';
import 'package:flutter_apt/features/billing/presentation/billing_screen.dart';
import 'package:flutter_apt/features/billing/presentation/invoice_detail_screen.dart';
import 'package:flutter_apt/features/contracts/presentation/contract_detail_screen.dart';
import 'package:flutter_apt/features/contracts/presentation/contracts_screen.dart';
import 'package:flutter_apt/features/dashboard/presentation/dashboard_screen.dart';
import 'package:flutter_apt/features/incidents/presentation/incident_create_screen.dart';
import 'package:flutter_apt/features/incidents/presentation/incident_detail_screen.dart';
import 'package:flutter_apt/features/incidents/presentation/incidents_screen.dart';
import 'package:flutter_apt/features/notifications/presentation/notifications_screen.dart';
import 'package:flutter_apt/features/payment/presentation/payment_create_screen.dart';
import 'package:flutter_apt/features/profile/presentation/profile_screen.dart';
import 'package:flutter_apt/features/services/presentation/services_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

class _AuthRouterRefreshNotifier extends ChangeNotifier {
  _AuthRouterRefreshNotifier(Ref ref) {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (previous?.status != next.status) {
        notifyListeners();
      }
    });
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _AuthRouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final loc = state.matchedLocation;

      if (authState.status == AuthStatus.checking) {
        return loc == '/splash' ? null : '/splash';
      }

      if (authState.status == AuthStatus.unauthenticated) {
        return loc == '/login' ? null : '/login';
      }

      if (loc == '/login' || loc == '/splash') {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/billing',
                builder: (context, state) {
                  final tab =
                      int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
                  return BillingScreen(initialTab: tab);
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/incidents',
                builder: (context, state) => const IncidentsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/services',
                builder: (context, state) {
                  final tab =
                      int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
                  return ServicesScreen(initialTab: tab);
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/apartments',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ApartmentsScreen(),
      ),
      GoRoute(
        path: '/apartments/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return ApartmentDetailScreen(apartmentId: id);
        },
      ),
      GoRoute(
        path: '/contracts',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ContractsScreen(),
      ),
      GoRoute(
        path: '/contracts/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return ContractDetailScreen(contractId: id);
        },
      ),
      GoRoute(
        path: '/billing/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return InvoiceDetailScreen(invoiceId: id);
        },
      ),
      GoRoute(
        path: '/billing/:id/pay',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return PaymentCreateScreen(invoiceId: id);
        },
      ),
      GoRoute(
        path: '/incidents/create',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final aptId = int.tryParse(state.uri.queryParameters['canHoId'] ?? '');
          return IncidentCreateScreen(initialApartmentId: aptId);
        },
      ),
      GoRoute(
        path: '/incidents/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return IncidentDetailScreen(incidentId: id);
        },
      ),
      GoRoute(
        path: '/notifications',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const NotificationsScreen(),
      ),
    ],
  );
});
