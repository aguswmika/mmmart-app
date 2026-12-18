import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:signals_flutter/signals_flutter.dart';

import '../modules/auth/controllers/session_controller.dart';
import '../modules/auth/views/pages/login_page.dart';
import '../modules/auth/views/pages/restore_failed_page.dart';
import '../modules/auth/views/pages/splash_page.dart';
import '../modules/scan/views/pages/scan_page.dart';
import '../modules/stock/views/pages/home_page.dart';
import '../modules/stock/views/pages/product_detail_page.dart';
import '../modules/stock/views/pages/product_list_page.dart';
import 'views/app_shell.dart';

abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const restoreFailed = '/restore-failed';
  static const home = '/';
  static const products = '/products';
  static const productDetail = '/products/:id';
  static const scan = '/scan';
}

/// Bridges the session signal to a [Listenable] for go_router.
class SessionRefreshListenable extends ChangeNotifier {
  SessionRefreshListenable(SessionController session) {
    _stop = effect(() {
      session.state.value;
      notifyListeners();
    });
  }

  late final void Function() _stop;

  @override
  void dispose() {
    _stop();
    super.dispose();
  }
}

/// A router and the listener that must be disposed with it.
class AppRouter {
  AppRouter._(this.router, this._refresh);

  final GoRouter router;
  final SessionRefreshListenable _refresh;

  void dispose() {
    router.dispose();
    _refresh.dispose();
  }
}

AppRouter buildRouter(SessionController session) {
  final refresh = SessionRefreshListenable(session);
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: refresh,
    redirect: (context, state) {
      final here = state.matchedLocation;
      final target = switch (session.state.value) {
        SessionRestoring() => AppRoutes.splash,
        SessionSignedOut() => AppRoutes.login,
        SessionRestoreFailed() => AppRoutes.restoreFailed,
        SessionSignedIn() =>
          (here == AppRoutes.login ||
                  here == AppRoutes.splash ||
                  here == AppRoutes.restoreFailed)
              ? AppRoutes.home
              : here,
      };
      return target == here ? null : target;
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashPage()),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginPage()),
      GoRoute(
        path: AppRoutes.restoreFailed,
        builder: (_, _) => RestoreFailedPage(session: session),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (_, _) => HomePage(session: session),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.products,
                builder: (_, _) => ProductListPage(session: session),
              ),
            ],
          ),
        ],
      ),
      // Outside the shell: the camera runs only while this page is open.
      GoRoute(path: AppRoutes.scan, builder: (_, _) => const ScanPage()),
      // Outside the shell: the detail screen is full screen with a back button.
      GoRoute(
        path: AppRoutes.productDetail,
        builder: (_, state) => ProductDetailPage(
          session: session,
          productId: state.pathParameters['id']!,
          highlightedVariantId: state.uri.queryParameters['variant'],
        ),
      ),
    ],
  );
  return AppRouter._(router, refresh);
}
