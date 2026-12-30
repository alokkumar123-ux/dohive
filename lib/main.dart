import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'constants/theme.dart';
import 'providers/govt_alerts_provider.dart';
import 'providers/job_provider.dart';
import 'screens/main_screen.dart';
import 'screens/phone_auth_screen.dart';
import 'services/firebase_service.dart';
import 'services/govt_alert_service.dart';
import 'widgets/apple_ios_frame.dart';
import 'widgets/govt_alert_bridge.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set system UI overlay style to iOS light style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // Initialize Firebase with DefaultFirebaseOptions
  await FirebaseService().initialize();

  runApp(const DohiveApp());
}

class DohiveApp extends StatefulWidget {
  const DohiveApp({super.key});

  @override
  State<DohiveApp> createState() => _DohiveAppState();
}

class _DohiveAppState extends State<DohiveApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => JobProvider()),
        ChangeNotifierProvider(
          create: (_) => GovtAlertsProvider(
            FirebaseService().isLiveFirebase ? GovtAlertService.instance : null,
          ),
        ),
      ],
      child: MaterialApp(
        title: 'Dohive - Jobs. Gigs. A Brighter You.',
        debugShowCheckedModeBanner: false,
        navigatorKey: _navigatorKey,
        scaffoldMessengerKey: _messengerKey,
        builder: (context, child) => GovtAlertBridge(
          navigatorKey: _navigatorKey,
          messengerKey: _messengerKey,
          child: child!,
        ),
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: DohiveTheme.background,
          primaryColor: DohiveTheme.primaryTeal,
          colorScheme: ColorScheme.fromSeed(
            seedColor: DohiveTheme.primaryTeal,
            primary: DohiveTheme.primaryTeal,
            secondary: DohiveTheme.coral,
            surface: DohiveTheme.surfaceWhite,
          ),
          fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: IconThemeData(color: Color(0xFF0F172A)),
            systemOverlayStyle: SystemUiOverlayStyle.dark,
          ),
          cupertinoOverrideTheme: const CupertinoThemeData(
            primaryColor: DohiveTheme.primaryTeal,
            scaffoldBackgroundColor: DohiveTheme.background,
            barBackgroundColor: Colors.white,
          ),
        ),
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = Provider.of<JobProvider>(context).isAuthenticated;
    if (!isAuthenticated) {
      return const PhoneAuthScreen();
    }
    return const AppleIosFrame(child: MainScreen());
  }
}
