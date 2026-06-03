import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'screens/auth_wrapper.dart';
import 'services/analytics_service.dart';
import 'services/auth_service.dart';
import 'services/ble_manager.dart';
import 'services/logger_service.dart';
import 'services/lock_controller.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  await AnalyticsService.initializeCrashReporting();
  LoggerService.info('App initialized successfully');

  runApp(const ProximityVaultApp());
}

class ProximityVaultApp extends StatelessWidget {
  const ProximityVaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => BleManager()),
        ChangeNotifierProxyProvider<BleManager, LockController>(
          create: (context) =>
              LockController(bleManager: context.read<BleManager>()),
          update: (_, bleManager, previous) =>
              previous ?? LockController(bleManager: bleManager),
        ),
      ],
      child: MaterialApp(
        title: 'Proximity Vault',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const AuthWrapper(),
      ),
    );
  }
}