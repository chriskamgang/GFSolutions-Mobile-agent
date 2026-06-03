import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../screens/splash_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/pin_screen.dart';
import '../screens/home_screen.dart';
import '../screens/collecte/collecte_screen.dart';
import '../screens/retrait/retrait_screen.dart';
import '../screens/prospection/prospection_screen.dart';
import '../screens/prospection/prospection_list_screen.dart';
import '../screens/rapport/rapport_screen.dart';
import '../screens/sync/sync_screen.dart';
import '../screens/enquete/enquete_list_screen.dart';
import '../screens/enquete/enquete_form_screen.dart';
import '../screens/scan/scan_screen.dart';
import '../screens/callbox/callbox_home_screen.dart';
import '../screens/callbox/callbox_deposit_screen.dart';
import '../screens/callbox/callbox_withdrawal_screen.dart';
import '../screens/callbox/callbox_transfer_screen.dart';
import '../screens/callbox/callbox_history_screen.dart';

GoRouter createRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: auth,
    redirect: (context, state) {
      final loggedIn = auth.isAuthenticated;
      final loc = state.matchedLocation;
      const publicRoutes = ['/splash', '/onboarding', '/login', '/pin'];

      if (!loggedIn && !publicRoutes.contains(loc)) return '/login';
      if (loggedIn && loc == '/login') return '/pin';
      if (loggedIn && loc == '/pin') return null;
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/pin', builder: (_, __) => const PinScreen()),

      // ===== ROUTES AGENT =====
      GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
      GoRoute(path: '/collecte', builder: (_, __) => const CollecteScreen()),
      GoRoute(path: '/retrait', builder: (_, __) => const RetraitScreen()),
      GoRoute(path: '/prospection', builder: (_, __) => const ProspectionScreen()),
      GoRoute(path: '/prospection/list', builder: (_, __) => const ProspectionListScreen()),
      GoRoute(path: '/rapport', builder: (_, __) => const RapportScreen()),
      GoRoute(path: '/sync', builder: (_, __) => const SyncScreen()),
      GoRoute(path: '/enquetes', builder: (_, __) => const EnqueteListScreen()),
      GoRoute(path: '/enquetes/form', builder: (_, state) =>
          EnqueteFormScreen(templateId: state.uri.queryParameters['templateId'] ?? '')),
      GoRoute(path: '/scan', builder: (_, __) => const ScanScreen()),

      // ===== ROUTES CALLBOX =====
      GoRoute(path: '/callbox', builder: (_, __) => const CallboxHomeScreen()),
      GoRoute(path: '/callbox/deposit', builder: (_, __) => const CallboxDepositScreen()),
      GoRoute(path: '/callbox/withdrawal', builder: (_, __) => const CallboxWithdrawalScreen()),
      GoRoute(path: '/callbox/transfer', builder: (_, __) => const CallboxTransferScreen()),
      GoRoute(path: '/callbox/history', builder: (_, __) => const CallboxHistoryScreen()),
    ],
  );
}
