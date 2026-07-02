import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:amplify_auth_cognito/amplify_auth_cognito.dart';
import 'package:amplify_api/amplify_api.dart';
import 'package:amplify_authenticator/amplify_authenticator.dart';

import 'core/theme/app_theme.dart';
import 'providers/kitchen_store.dart';
import 'services/auth_service.dart';
import 'services/api_client.dart';
import 'services/notification_service.dart';
import 'screens/root_screen.dart';
import 'amplifyconfiguration.dart';
import 'screens/auth_screen.dart';

// ── FCM background handler (must be top-level) ────────────────────────────────
@pragma('vm:entry-point')
Future<void> _fcmBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

// ── Entry point ───────────────────────────────────────────────────────────────
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Status bar style
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor:            Colors.transparent,
    statusBarIconBrightness:   Brightness.light,
  ));
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Firebase
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(_fcmBackgroundHandler);
  } catch (e) {
    debugPrint('[main] Firebase init skipped: $e');
  }

  // Local Notifications Setup
  try {
    await NotificationService().init();
    await NotificationService().requestPermissions();
  } catch (e) {
    debugPrint('[main] Notification service init failed: $e');
  }

  // AWS Amplify
  try {
    final authPlugin = AmplifyAuthCognito();
    final apiPlugin = AmplifyAPI();
    await Amplify.addPlugins([authPlugin, apiPlugin]);
    await Amplify.configure(amplifyconfig);
  } catch (e) {
    debugPrint('[main] Amplify configure skipped: $e');
  }

  // Build dependency graph
  final auth = KAuthService();
  final api  = KApiClient(auth);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => KitchenStore(auth: auth, api: api),
        ),
      ],
      child: const KitchenOSApp(),
    ),
  );
}

class KitchenOSApp extends StatelessWidget {
  const KitchenOSApp({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();

    return Authenticator(
      authenticatorBuilder: customAuthBuilder,
      child: ScreenUtilInit(
        designSize: const Size(520, 1125),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) {
          return MaterialApp(
            title: 'KitchenOS',
            debugShowCheckedModeBanner: false,
            themeMode: store.themeMode,
            theme:     buildLightTheme(),
            darkTheme: buildDarkTheme(),
            builder: store.bootDone ? Authenticator.builder() : null,
            home:      const RootScreen(),
          );
        },
      ),
    );
  }
}
