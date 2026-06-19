import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:local_auth/local_auth.dart';

class SessionGuardViewModel extends ChangeNotifier {
  static const Duration _idleTimeout = Duration(minutes: 2);
  static const Duration _checkInterval = Duration(seconds: 15);

  final LocalAuthentication _localAuth = LocalAuthentication();

  Timer? _timer;
  bool _authenticated = false;
  bool _locked = false;
  bool _bioBusy = false;
  bool _forceLogout = false;
  DateTime _lastActivity = DateTime.now();
  DateTime? _lastBackgroundAt;
  int _failedAttempts = 0;

  bool get locked => _locked;
  bool get bioBusy => _bioBusy;
  bool get forceLogout => _forceLogout;
  int get failedAttempts => _failedAttempts;

  void syncAuthState({required bool authenticated}) {
    if (_authenticated == authenticated) {
      return;
    }

    _authenticated = authenticated;
    if (!authenticated) {
      _stopTimer();
      _locked = false;
      _forceLogout = false;
      _failedAttempts = 0;
      _lastBackgroundAt = null;
    } else {
      _lastActivity = DateTime.now();
      _startTimer();
    }

    notifyListeners();
  }

  void recordActivity() {
    if (!_authenticated || _locked) return;
    _lastActivity = DateTime.now();
  }

  void handleLifecycleState(AppLifecycleState state) {
    if (!_authenticated) return;

    switch (state) {
      case AppLifecycleState.resumed:
        final backgroundAt = _lastBackgroundAt;
        if (backgroundAt != null &&
            DateTime.now().difference(backgroundAt) >= _idleTimeout) {
          lock(reason: 'Session expired while in background');
        }
        _lastBackgroundAt = null;
        _startTimer();
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _lastBackgroundAt ??= DateTime.now();
        lock(reason: 'App moved to background');
        break;
      case AppLifecycleState.hidden:
        lock(reason: 'App hidden');
        break;
    }
  }

  void lock({String? reason}) {
    if (!_authenticated) return;
    _locked = true;
    _lastActivity = DateTime.now();
    _startTimer();
    notifyListeners();
  }

  Future<bool> unlock() async {
    if (!_locked) return true;
    if (_bioBusy) return false;

    _bioBusy = true;
    notifyListeners();

    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isAvailable = canCheck || await _localAuth.isDeviceSupported();
      if (!isAvailable) {
        _failedAttempts++;
        _evaluateFailures();
        return false;
      }

      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Re-authenticate to continue using Smart Attendance',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
          useErrorDialogs: true,
          sensitiveTransaction: true,
        ),
      );

      if (authenticated) {
        _locked = false;
        _forceLogout = false;
        _failedAttempts = 0;
        _lastActivity = DateTime.now();
        _startTimer();
        notifyListeners();
        return true;
      }

      _failedAttempts++;
      _evaluateFailures();
      return false;
    } catch (_) {
      _failedAttempts++;
      _evaluateFailures();
      return false;
    } finally {
      _bioBusy = false;
      notifyListeners();
    }
  }

  void reset() {
    _stopTimer();
    _authenticated = false;
    _locked = false;
    _bioBusy = false;
    _forceLogout = false;
    _failedAttempts = 0;
    _lastBackgroundAt = null;
    _lastActivity = DateTime.now();
    notifyListeners();
  }

  void _startTimer() {
    _timer?.cancel();
    if (!_authenticated || _locked) {
      return;
    }

    _timer = Timer.periodic(_checkInterval, (_) {
      if (!_authenticated || _locked) return;
      final idle = DateTime.now().difference(_lastActivity);
      if (idle >= _idleTimeout) {
        lock(reason: 'Idle timeout reached');
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _evaluateFailures() {
    if (_failedAttempts >= 3) {
      _forceLogout = true;
      _locked = true;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _stopTimer();
    super.dispose();
  }
}
