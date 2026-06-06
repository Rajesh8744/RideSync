import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'providers/group_provider.dart';
import 'providers/auth_provider.dart' as ap;
import 'services/auth_service.dart';
import 'theme/app_theme.dart';

import 'screens/auth/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/staging_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/hud_screen.dart';
import 'screens/waypoint_planner_screen.dart';
import 'screens/ride_history_screen.dart';
import 'screens/leaderboard_screen.dart';
import 'screens/route_discovery_screen.dart';
import 'screens/challenges_screen.dart';
import 'firebase_options.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:google_fonts/google_fonts.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterForegroundTask.initCommunicationPort();

  // Force portrait mode
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Premium status bar style
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.bg0,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  if (Firebase.apps.isEmpty) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (e) {
      debugPrint("Firebase init failed: $e");
    }
  }

  try {
    await AuthService().initGoogleSignIn();
  } catch (e) {
    debugPrint("Google Sign-In init failed: $e");
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ap.AuthProvider()),
        ChangeNotifierProvider(create: (_) => GroupProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RideSync',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const AppRouter(),
      routes: {
        '/profile': (context) => const ProfileScreen(),
        '/hud': (context) => const HudScreen(),
        '/waypoints': (context) => const WaypointPlannerScreen(),
        '/leaderboard': (context) => const LeaderboardScreen(),
        '/route-discovery': (context) => const RouteDiscoveryScreen(),
        '/ride-history': (context) => const RideHistoryScreen(),
        '/challenges': (context) => const ChallengesScreen(),
      },
    );
  }
}

class AppRouter extends StatefulWidget {
  const AppRouter({super.key});

  @override
  State<AppRouter> createState() => _AppRouterState();
}

class _AppRouterState extends State<AppRouter> {
  _RouterState _state = _RouterState.checkingAuth;
  bool _hasActiveGroup = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndInit());
  }

  Future<void> _checkAndInit() async {
    final auth = Provider.of<ap.AuthProvider>(context, listen: false);

    if (!auth.isLoggedIn) {
      if (mounted) setState(() => _state = _RouterState.notLoggedIn);
      return;
    }

    if (mounted) setState(() => _state = _RouterState.initializing);

    final gp = Provider.of<GroupProvider>(context, listen: false);
    final bool hadGroup = await gp.initSession(
      uid: auth.uid,
      displayName: auth.displayName,
    );

    if (mounted) {
      setState(() {
        _hasActiveGroup = hadGroup;
        _state = _RouterState.ready;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<ap.AuthProvider>(context);

    if (!auth.isLoggedIn && _state != _RouterState.notLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _state = _RouterState.notLoggedIn;
            _hasActiveGroup = false;
          });
        }
      });
    }

    if (auth.isLoggedIn && _state == _RouterState.notLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndInit());
    }

    switch (_state) {
      case _RouterState.notLoggedIn:
        return const LoginScreen();

      case _RouterState.checkingAuth:
      case _RouterState.initializing:
        return Scaffold(
          backgroundColor: AppColors.bg0,
          body: Container(
            decoration: const BoxDecoration(gradient: AppGradients.heroBackground),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Gold logo mark
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.gold, width: 2),
                      color: AppColors.bg1,
                    ),
                    child: const Icon(Icons.route, color: AppColors.gold, size: 34),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      color: AppColors.gold,
                      strokeWidth: 2.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Syncing your profile...',
                    style: GoogleFonts.inter(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

      case _RouterState.ready:
        if (_hasActiveGroup) return StagingScreen();
        return DashboardScreen();
    }
  }
}

enum _RouterState { checkingAuth, initializing, notLoggedIn, ready }
