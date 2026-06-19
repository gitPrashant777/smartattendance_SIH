import 'package:flutter/material.dart';

import '../../models/attendance_model.dart';
import '../../models/user_model.dart';
import '../../screens/AttendanceSuccessScreen.dart';
import '../../screens/LecturesScreen.dart';
import '../../screens/ProfileScreen.dart';
import '../../screens/dashboard_screen.dart';
import '../../screens/face_verification_screen.dart';
import '../../screens/qr_scanner_screen.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/Register_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String dashboard = '/dashboard';
  static const String lectures = '/lectures';
  static const String profile = '/profile';
  static const String faceVerification = '/face-verification';
  static const String qrScanner = '/qr-scanner';
  static const String attendanceSuccess = '/attendance-success';
}

class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      case AppRoutes.register:
        return MaterialPageRoute(builder: (_) => const RegisterScreen());
      case AppRoutes.dashboard:
        return MaterialPageRoute(builder: (_) => const DashboardScreen());
      case AppRoutes.lectures:
        return MaterialPageRoute(builder: (_) => const LecturesScreen());
      case AppRoutes.faceVerification:
        return MaterialPageRoute(builder: (_) => const FaceVerificationScreen());
      case AppRoutes.qrScanner:
        return MaterialPageRoute(builder: (_) => const QRScannerScreen());
      case AppRoutes.profile:
        final user = settings.arguments;
        if (user is User) {
          return MaterialPageRoute(
            builder: (_) => ProfileScreen(user: user),
          );
        }
        return _errorRoute('Profile route expects a User argument');
      case AppRoutes.attendanceSuccess:
        final args = settings.arguments;
        if (args is Map<String, dynamic>) {
          return MaterialPageRoute(
            builder: (_) => AttendanceSuccessScreen(
              qrData: args['qrData'] as String,
              attendance: args['attendance'] as Attendance,
              lecture: args['lecture'] as Map<String, dynamic>,
            ),
          );
        }
        return _errorRoute('Attendance success route expects a payload map');
      default:
        return _errorRoute('Unknown route: ${settings.name}');
    }
  }

  static Route<dynamic> _errorRoute(String message) {
    return MaterialPageRoute(
      builder: (_) => Scaffold(
        body: Center(child: Text(message)),
      ),
    );
  }
}
