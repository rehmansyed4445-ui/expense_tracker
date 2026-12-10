import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'firebase_options.dart';
import 'screens/session_gate.dart';
import 'screens/sign_in_screen.dart';
import 'services/app_lock_service.dart';
import 'services/auth_service.dart';
import 'services/discovery_service.dart';
import 'services/notification_service.dart';
import 'services/storage.dart';
import 'state/expense_store.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'widgets/app_lock_gate.dart';
import 'widgets/discovery_ring.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFFF6F3EC),
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const BootApp());
}

class _AppDeps {
  final ExpenseStore store;
  final AuthService auth;
  const _AppDeps({required this.store, required this.auth});
}

class BootApp extends StatefulWidget {
  const BootApp({super.key});
  @override
  State<BootApp> createState() => _BootAppState();
}

class _BootAppState extends State<BootApp> {
  Future<_AppDeps>? _initFuture;
  ExpenseStore? _notifStore;

  @override
  void initState() {
    super.initState();
    _startInit();
  }

  void _startInit() {
    setState(() {
      _initFuture = _initialize();
    });
  }

  void _onStoreForNotifications() {
    final s = _notifStore;
    if (s != null) NotificationService.instance.scheduleSoon(s);
  }

  Future<_AppDeps> _initialize() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final storage = TransactionStorage();
    await storage.migrateFromPrefsIfNeeded();
    final store = ExpenseStore(storage);
    await store.load();
    await store.loadRecurring();
    await store.prepareSyncSafety();
    await store.materializeRecurring();
    final auth = AuthService();
    await auth.initialize();
    await AppLockService.instance.init();
    await DiscoveryService.instance.init();
    DiscoveryService.instance.bind(store: store, auth: auth);
    await NotificationService.instance.init();

    _notifStore = store;
    store.addListener(_onStoreForNotifications);
    await NotificationService.instance.schedule(store);

    return _AppDeps(store: store, auth: auth);
  }

  @override
  void dispose() {
    _notifStore?.removeListener(_onStoreForNotifications);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spendora - Expense Tracker',
      navigatorKey: spendoraNavigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: FutureBuilder<_AppDeps>(
        future: _initFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 42),
                      const SizedBox(height: 16),
                      Text(
                        'Spendora could not start.\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: _startInit,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          final deps = snapshot.data;
          return SplashScreen(
            ready: deps != null,
            builder: () => ExpenseApp(store: deps!.store, auth: deps.auth),
          );
        },
      ),
    );
  }
}

class ExpenseApp extends StatefulWidget {
  const ExpenseApp({super.key, required this.store, required this.auth});
  final ExpenseStore store;
  final AuthService auth;
  @override
  State<ExpenseApp> createState() => _ExpenseAppState();
}

class _ExpenseAppState extends State<ExpenseApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.auth.addListener(_onAuthChanged);
    DiscoveryService.instance.addListener(_onDiscovery);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.auth.removeListener(_onAuthChanged);
    DiscoveryService.instance.removeListener(_onDiscovery);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.store.materializeRecurring();
      NotificationService.instance.scheduleSoon(widget.store);
      DiscoveryService.instance.refreshFlags();
      DiscoveryService.instance.syncFromStore(widget.store);
    }
  }

  void _onDiscovery() {
    final event = DiscoveryService.instance.consumeEvent();
    if (event == null) return;
    if (AppLockService.instance.isLocked) return;
    showDiscoveryCelebration(event);
  }

  void _onAuthChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return AppLockGate(
      store: widget.store,
      auth: widget.auth,
      child: widget.auth.canAccessApp
          ? SessionGate(store: widget.store, auth: widget.auth)
          : SignInScreen(auth: widget.auth),
    );
  }
}
