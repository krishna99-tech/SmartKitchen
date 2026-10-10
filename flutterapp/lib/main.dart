import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:newsmartkitchen/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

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
import 'screens/auth_screen.dart';
import 'amplifyconfiguration.dart';

// ── FCM background handler (must be top-level) ────────────────────────────────
@pragma('vm:entry-point')
Future<void> _fcmBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

// ── Entry point ───────────────────────────────────────────────────────────────
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Global Error Catcher (replaces the Grey Screen of Death)
  ErrorWidget.builder = (FlutterErrorDetails details) {
    final exceptionStr = details.exceptionAsString();
    // Suppress non-fatal framework semantics/accessibility assertion warnings
    if (exceptionStr.contains('parentDataDirty') || exceptionStr.contains('semantics')) {
      debugPrint('Suppressed framework semantics assertion: $exceptionStr');
      return const SizedBox.shrink();
    }

    return Material(
      color: Colors.black87,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.redAccent, size: 60),
              const SizedBox(height: 16),
              const Text(
                'Oops, something went wrong!',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                details.exceptionAsString(),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  };
  // Load environment variables
  await dotenv.load(fileName: ".env");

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

class KitchenOSApp extends StatefulWidget {
  const KitchenOSApp({super.key});

  @override
  State<KitchenOSApp> createState() => _KitchenOSAppState();
}

class _KitchenOSAppState extends State<KitchenOSApp> {
  late AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  void _initDeepLinks() {
    _appLinks = AppLinks();
    
    // Handle link when app is in background / foreground
    _linkSubscription = _appLinks.uriLinkStream.listen((uri) {
      debugPrint('Voice Command Intent Received: $uri');
      // e.g. smartkitchen://voice/inventory
      if (uri.path.contains('inventory')) {
        // Here we would route to the inventory screen or trigger TTS
        debugPrint('Routing to Inventory via Voice Intent');
      }
    });
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();

    return ScreenUtilInit(
      designSize: const Size(520, 1125),
        minTextAdapt: true,
        splitScreenMode: true,
      builder: (context, child) {
        return Authenticator(
          authenticatorBuilder: customAuthBuilder,
          child: MaterialApp(
            title: 'KitchenOS',
            debugShowCheckedModeBanner: false,
            themeMode: store.themeMode,
            theme:     buildLightTheme(),
            darkTheme: buildDarkTheme(),
            builder: Authenticator.builder(),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('en', ''), // English
            ],
            home:      const RootScreen(),
          ),
        );
      },
      );
  }
}
