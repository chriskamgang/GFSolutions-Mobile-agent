import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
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
    initialLocation: '/login',
    refreshListenable: auth,
    redirect: (context, state) {
      final loggedIn = auth.isAuthenticated;
      final loc = state.matchedLocation;
      final isLogin = loc == '/login';
      final isPin = loc == '/pin';

      if (!loggedIn) return isLogin ? null : '/login';
      if (isLogin) return '/pin';
      if (isPin) return null;
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/pin', builder: (_, _) => const PinScreen()),

      // ===== ROUTES AGENT =====
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(path: '/collecte', builder: (_, _) => const CollecteScreen()),
      GoRoute(path: '/retrait', builder: (_, _) => const RetraitScreen()),
      GoRoute(path: '/prospection', builder: (_, _) => const ProspectionScreen()),
      GoRoute(path: '/prospection/list', builder: (_, _) => const ProspectionListScreen()),
      GoRoute(path: '/rapport', builder: (_, _) => const RapportScreen()),
      GoRoute(path: '/sync', builder: (_, _) => const SyncScreen()),
      GoRoute(path: '/enquetes', builder: (_, _) => const EnqueteListScreen()),
      GoRoute(path: '/enquetes/form', builder: (_, state) =>
          EnqueteFormScreen(templateId: state.uri.queryParameters['templateId'] ?? '')),
      GoRoute(path: '/scan', builder: (_, _) => const ScanScreen()),

      // ===== ROUTES CALLBOX =====
      GoRoute(path: '/callbox', builder: (_, _) => const CallboxHomeScreen()),
      GoRoute(path: '/callbox/deposit', builder: (_, _) => const CallboxDepositScreen()),
      GoRoute(path: '/callbox/withdrawal', builder: (_, _) => const CallboxWithdrawalScreen()),
      GoRoute(path: '/callbox/transfer', builder: (_, _) => const CallboxTransferScreen()),
      GoRoute(path: '/callbox/history', builder: (_, _) => const CallboxHistoryScreen()),
    ],
  );
}
