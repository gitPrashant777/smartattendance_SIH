import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_scope.dart';
import 'core/constants/app_colors.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/session_security_shell.dart';
import 'data/repositories/app_repository.dart';
import 'screens/auth/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'viewmodels/app_view_model.dart';
import 'viewmodels/session_guard_view_model.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        Provider<AppRepository>(create: (_) => AppRepository()),
        ChangeNotifierProvider<AppViewModel>(
          create: (context) => AppViewModel(
            repository: context.read<AppRepository>(),
          ),
        ),
        ChangeNotifierProxyProvider<AppViewModel, SessionGuardViewModel>(
          create: (_) => SessionGuardViewModel(),
          update: (_, appVm, sessionGuard) {
            final guard = sessionGuard ?? SessionGuardViewModel();
            guard.syncAuthState(authenticated: appVm.currentUser != null);
            return guard;
          },
        ),
      ],
      child: const SmartAttendanceApp(),
    ),
  );
}

class SmartAttendanceApp extends StatelessWidget {
  const SmartAttendanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Attendance',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      onGenerateRoute: AppRouter.onGenerateRoute,
      builder: (context, child) {
        return SessionSecurityShell(
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String _loadingMessage = 'Loading...';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAuthStatus());
  }

  Future<void> _checkAuthStatus() async {
    _updateLoadingMessage('Checking authentication...');
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;
    final vm = AppScope.read(context);
    final isLoggedIn = await vm.bootstrap();

    if (!mounted) return;

    if (isLoggedIn) {
      _updateLoadingMessage('Loading dashboard...');
      await Future.delayed(const Duration(milliseconds: 300));
    } else {
      _updateLoadingMessage('Redirecting to login...');
      await Future.delayed(const Duration(milliseconds: 300));
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => isLoggedIn
            ? const DashboardScreen()
            : const LoginScreen(),
      ),
    );
  }

  void _updateLoadingMessage(String message) {
    if (!mounted) return;
    setState(() => _loadingMessage = message);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.appGradient),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  gradient: AppColors.accentGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.school,
                  color: Colors.white,
                  size: 40,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Smart Attendance',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Face Recognition & QR Code System',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 48),
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
                strokeWidth: 3,
              ),
              const SizedBox(height: 16),
              Text(
                _loadingMessage,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
