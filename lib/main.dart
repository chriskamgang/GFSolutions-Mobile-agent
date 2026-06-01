import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'config/theme.dart' show AppTheme;
import 'config/routes.dart';
import 'providers/auth_provider.dart';
import 'providers/cash_provider.dart';
import 'providers/sync_provider.dart';
import 'services/connectivity_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR', null);

  final authProvider = AuthProvider();
  await authProvider.init();
  await ConnectivityService().init();

  runApp(MyApp(authProvider: authProvider));
}

class MyApp extends StatefulWidget {
  final AuthProvider authProvider;
  const MyApp({super.key, required this.authProvider});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final CashProvider _cashProvider;
  late final SyncProvider _syncProvider;

  @override
  void initState() {
    super.initState();
    _cashProvider = CashProvider();
    _syncProvider = SyncProvider();
    if (widget.authProvider.isAuthenticated) {
      _cashProvider.init();
      _syncProvider.init();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: widget.authProvider),
        ChangeNotifierProvider.value(value: _cashProvider),
        ChangeNotifierProvider.value(value: _syncProvider),
      ],
      child: Builder(
        builder: (context) {
          final auth = context.watch<AuthProvider>();
          final router = createRouter(auth);
          return MaterialApp.router(
            title: 'GFS Agent',
            theme: AppTheme.lightTheme,
            debugShowCheckedModeBanner: false,
            routerConfig: router,
          );
        },
      ),
    );
  }
}
