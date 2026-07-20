import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:storewise/theme/theme.dart';
import 'package:storewise/l10n/localizations.dart';
import 'package:storewise/database/database_helper.dart';
import 'package:logging/logging.dart';
import 'package:storewise/router.dart';
import 'package:storewise/services/notification_service.dart';
import 'package:storewise/services/sync_engine.dart';
import 'package:flutter/widgets.dart';
import 'dart:async';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set preferred orientations to portrait only
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Configure logging
  Logger.root.level = Level.ALL;
  Logger.root.onRecord.listen((record) {
    // Logging configured but print statements removed
  });

  final log = Logger('main');
  log.info('Starting StoreWise application...');

  try {
    // Set up method channel for deep links
    const platform = MethodChannel('app.channel.shared.data');
    platform.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'handleDeepLink') {
        final uri = Uri.parse(call.arguments as String);
        if (uri.host == 'import' && uri.pathSegments.isNotEmpty) {
          final transferId = uri.pathSegments.first;
          router.go('/home?transferId=$transferId');
        }
      }
    });

    runApp(const MyApp());
  } catch (e, stackTrace) {
    log.severe('Failed to start application', e, stackTrace);
    rethrow;
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Do not block first paint. Initialize heavy services after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_initServicesInBackground());
      // Start periodic sync while app is in foreground (Drive has no push notifications).
      SyncEngine().startPeriodicSync();
    });

    // Sync on app start (background, never crash / spam stack traces).
    unawaited(_syncOnStart());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SyncEngine().stopPeriodicSync();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Sync when app comes to foreground - pull remote changes, then push local changes
      unawaited(_safeSync(reason: 'app_resumed'));
      SyncEngine().startPeriodicSync();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.inactive) {
      // If the user leaves quickly after edits, don't lose the debounced push.
      // Best-effort: flush pending debounced sync, then stop polling.
      try {
        SyncEngine().flushDebouncedSync();
      } catch (_) {}
      // Stop polling in background to save battery.
      SyncEngine().stopPeriodicSync();
    }
  }

  Future<void> _syncOnStart() async {
    // Small delay to ensure everything is initialized
    await Future.delayed(const Duration(seconds: 2));
    // Sync on app launch: Pull data from sync service if available, then push local changes
    await _safeSync(reason: 'app_start');
  }

  Future<void> _safeSync({required String reason}) async {
    final log = Logger('startup_sync');
    try {
      await SyncEngine().sync();
    } catch (e, stackTrace) {
      // Startup sync must never surface as an unhandled exception; it is best-effort.
      log.warning('Sync failed ($reason)', e, stackTrace);
    }
  }

  Future<void> _initServicesInBackground() async {
    final log = Logger('startup');

    try {
      log.info('Initializing database (background)...');
      await DatabaseHelper().database;
      log.info('Database initialized');
    } catch (e, stackTrace) {
      log.warning('Database init failed', e, stackTrace);
    }

    try {
      log.info('Initializing notification service (background)...');
      await NotificationService().init();
      // Rescheduling can be expensive if there are many items; keep it off the critical path.
      unawaited(NotificationService().rescheduleAllFromDatabase());
      log.info('Notification service initialized');
    } catch (e, stackTrace) {
      log.warning('Notification service init failed', e, stackTrace);
    }

    try {
      log.info('Initializing sync engine (background)...');
      await SyncEngine().initialize();
      log.info('Sync engine initialized');
    } catch (e, stackTrace) {
      log.warning('Sync engine init failed (may not be available)', e, stackTrace);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'StoreWise',
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en', ''),
        Locale('de', ''),
        Locale('fr', ''),
        Locale('it', ''),
        Locale('es', ''),
      ],
    );
  }
}
