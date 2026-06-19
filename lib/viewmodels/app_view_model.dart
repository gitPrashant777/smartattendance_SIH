import 'package:flutter/foundation.dart';

import '../data/repositories/app_repository.dart';
import '../models/attendance_model.dart';
import '../models/lecture_model.dart';
import '../models/user_model.dart';

class AppViewModel extends ChangeNotifier {
  final AppRepository _repository;

  AppViewModel({AppRepository? repository}) : _repository = repository ?? AppRepository();

  User? _currentUser;
  List<Attendance> _recentAttendance = <Attendance>[];
  List<Lecture> _lectures = <Lecture>[];
  Map<String, dynamic> _attendanceStats = <String, dynamic>{
    'totalClasses': 0,
    'presentClasses': 0,
    'absentClasses': 0,
    'attendancePercentage': 0,
  };

  bool _authReady = false;
  bool _dashboardLoading = false;
  bool _lecturesLoading = false;
  bool _attendanceProcessing = false;
  bool _hasMarkedToday = false;
  String? _lastError;

  User? get currentUser => _currentUser;
  List<Attendance> get recentAttendance => List.unmodifiable(_recentAttendance);
  List<Lecture> get lectures => List.unmodifiable(_lectures);
  Map<String, dynamic> get attendanceStats => Map.unmodifiable(_attendanceStats);
  bool get authReady => _authReady;
  bool get dashboardLoading => _dashboardLoading;
  bool get lecturesLoading => _lecturesLoading;
  bool get attendanceProcessing => _attendanceProcessing;
  bool get hasMarkedToday => _hasMarkedToday;
  String? get lastError => _lastError;

  Future<bool> bootstrap() async {
    _setLoading(auth: true, error: null);
    try {
      final loggedIn = await _repository.isLoggedIn();
      if (!loggedIn) {
        _clearSessionState();
        _authReady = true;
        return false;
      }

      _currentUser = await _repository.getStoredUser();
      if (_currentUser == null) {
        _clearSessionState();
        _authReady = true;
        return false;
      }

      await loadDashboard(silent: true);
      _authReady = true;
      return true;
    } catch (e) {
      _lastError = e.toString();
      _clearSessionState();
      _authReady = true;
      return false;
    } finally {
      _clearLoading(auth: true);
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setLoading(auth: true, error: null);
    try {
      final result = await _repository.login(email: email, password: password);
      final success = result.success;
      if (success) {
        _currentUser = result.user ?? await _repository.getStoredUser();
        await loadDashboard(silent: true);
      } else {
        _lastError = result.message;
      }
      return success;
    } catch (e) {
      _lastError = e.toString();
      return false;
    } finally {
      _clearLoading(auth: true);
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String employeeId,
    required String role,
    required String department,
    String? userClass,
    String? section,
  }) async {
    _setLoading(auth: true, error: null);
    try {
      final result = await _repository.register(
        name: name,
        email: email,
        password: password,
        employeeId: employeeId,
        role: role,
        department: department,
        userClass: userClass,
        section: section,
      );
      final success = result.success;
      if (success) {
        _currentUser = result.user ?? await _repository.getStoredUser();
        await loadDashboard(silent: true);
      } else {
        _lastError = result.message;
      }
      return success;
    } catch (e) {
      _lastError = e.toString();
      return false;
    } finally {
      _clearLoading(auth: true);
    }
  }

  Future<void> loadDashboard({bool silent = false}) async {
    if (!silent) {
      _setLoading(dashboard: true, error: null);
    }

    try {
      final loggedIn = await _repository.isLoggedIn();
      if (!loggedIn) {
        _clearSessionState();
        return;
      }

      _currentUser ??= await _repository.getStoredUser();
      final savedValues = await _repository.loadSavedAttendanceValues();
      final localData = await _repository.loadLocalAttendance();
      final result = await _repository.getStudentAttendance(limit: 10);

      final mergedAttendance = <Attendance>[
        ...result.attendance,
        ...localData,
      ];
      final uniqueAttendance = <Attendance>[];
      for (final attendance in mergedAttendance) {
        final exists = uniqueAttendance.any((existing) =>
            existing.id == attendance.id ||
            (existing.markedAt.millisecondsSinceEpoch ==
                attendance.markedAt.millisecondsSinceEpoch &&
                existing.lectureName == attendance.lectureName));
        if (!exists) {
          uniqueAttendance.add(attendance);
        }
      }
      uniqueAttendance.sort((a, b) => b.markedAt.compareTo(a.markedAt));

      final baseStats = <String, dynamic>{
        'totalClasses': 0,
        'presentClasses': 0,
        'absentClasses': 0,
        'attendancePercentage': 0,
      };

      final statsData = result.statistics;
      if (statsData.isNotEmpty) {
        baseStats.addAll(statsData);
      }

      final manualCount = localData.length;
      baseStats['totalClasses'] = (baseStats['totalClasses'] ?? 0) + manualCount;
      baseStats['presentClasses'] = (baseStats['presentClasses'] ?? 0) + manualCount;

      if ((savedValues[AppRepository.presentKey] ?? 0) > (baseStats['presentClasses'] ?? 0)) {
        baseStats['presentClasses'] = savedValues[AppRepository.presentKey];
        baseStats['totalClasses'] = savedValues[AppRepository.totalKey];
      }

      final total = (baseStats['totalClasses'] ?? 0) as int;
      final present = (baseStats['presentClasses'] ?? 0) as int;
      baseStats['attendancePercentage'] = total > 0 ? ((present / total) * 100).round() : 0;

      _recentAttendance = uniqueAttendance;
      _attendanceStats = baseStats;
      _hasMarkedToday = _recentAttendance.any((attendance) =>
          _isSameDay(attendance.markedAt, DateTime.now()));
      _lastError = null;
    } catch (e) {
      _lastError = e.toString();
      final savedValues = await _repository.loadSavedAttendanceValues();
      final localData = await _repository.loadLocalAttendance();
      _recentAttendance = localData;
      _attendanceStats = <String, dynamic>{
        'totalClasses': savedValues[AppRepository.totalKey],
        'presentClasses': savedValues[AppRepository.presentKey],
        'absentClasses': 0,
        'attendancePercentage': savedValues[AppRepository.percentageKey],
      };
      _hasMarkedToday = false;
    } finally {
      if (!silent) {
        _clearLoading(dashboard: true);
      }
    }
  }

  Future<void> loadLectures() async {
    _setLoading(lectures: true, error: null);
    try {
      final result = await _repository.getStudentLectures(limit: 50);
      if (result.success) {
        _lectures = result.lectures;
        _lastError = null;
      } else {
        _lectures = <Lecture>[];
        _lastError = result.message;
      }
    } catch (e) {
      _lectures = <Lecture>[];
      _lastError = e.toString();
    } finally {
      _clearLoading(lectures: true);
    }
  }

  Future<Map<String, dynamic>> markAttendance(String qrData) async {
    _setLoading(attendance: true, error: null);
    try {
      final result = await _repository.markAttendance(qrData: qrData);
      if (result.success) {
        if (result.attendance != null) {
          await _repository.saveLocalAttendance(result.attendance!);
          _applyLocalAttendance(result.attendance!);
        }
        return <String, dynamic>{
          'success': true,
          'message': result.message,
          'attendance': result.attendance,
          'lecture': result.lecture,
          'raw': result.raw,
        };
      } else {
        _lastError = result.message;
      }
      return <String, dynamic>{
        'success': result.success,
        'message': result.message,
        'attendance': result.attendance,
        'lecture': result.lecture,
        'raw': result.raw,
      };
    } catch (e) {
      _lastError = e.toString();
      return <String, dynamic>{
        'success': false,
        'message': e.toString(),
      };
    } finally {
      _clearLoading(attendance: true);
    }
  }

  Future<void> addLocalAttendance(Attendance attendance) async {
    await _repository.saveLocalAttendance(attendance);
    _applyLocalAttendance(attendance);
    notifyListeners();
  }

  Future<void> logout() async {
    _setLoading(auth: true);
    await _repository.logout();
    await _repository.clearCachedAttendance();
    _clearSessionState();
    _clearLoading(auth: true);
    notifyListeners();
  }

  Future<Map<String, dynamic>> getProfile() => _repository.getProfile();

  Future<void> _saveAttendanceSnapshot() async {
    await _repository.saveAttendanceSnapshot(
      presentClasses: (_attendanceStats['presentClasses'] as num?)?.toInt() ?? 0,
      totalClasses: (_attendanceStats['totalClasses'] as num?)?.toInt() ?? 0,
      attendancePercentage: (_attendanceStats['attendancePercentage'] as num?)?.toInt() ?? 0,
    );
  }

  void _applyLocalAttendance(Attendance attendance) {
    if (_recentAttendance.any((existing) =>
        existing.markedAt.millisecondsSinceEpoch == attendance.markedAt.millisecondsSinceEpoch &&
        existing.lectureName == attendance.lectureName)) {
      return;
    }

    _recentAttendance = <Attendance>[attendance, ..._recentAttendance];
    if (_recentAttendance.length > 20) {
      _recentAttendance = _recentAttendance.take(20).toList();
    }

    _attendanceStats['totalClasses'] = (_attendanceStats['totalClasses'] ?? 0) + 1;
    _attendanceStats['presentClasses'] = (_attendanceStats['presentClasses'] ?? 0) + 1;
    final total = _attendanceStats['totalClasses'] as int;
    final present = _attendanceStats['presentClasses'] as int;
    _attendanceStats['attendancePercentage'] = total > 0 ? ((present / total) * 100).round() : 0;
    _attendanceStats['absentClasses'] = (total - present).clamp(0, total);
    _hasMarkedToday = true;
    _saveAttendanceSnapshot();
  }

  void _clearSessionState() {
    _currentUser = null;
    _recentAttendance = <Attendance>[];
    _lectures = <Lecture>[];
    _attendanceStats = <String, dynamic>{
      'totalClasses': 0,
      'presentClasses': 0,
      'absentClasses': 0,
      'attendancePercentage': 0,
    };
    _hasMarkedToday = false;
  }

  void _setLoading({
    bool auth = false,
    bool dashboard = false,
    bool lectures = false,
    bool attendance = false,
    String? error,
  }) {
    if (auth) _authReady = false;
    if (dashboard) _dashboardLoading = true;
    if (lectures) _lecturesLoading = true;
    if (attendance) _attendanceProcessing = true;
    if (error != null) _lastError = error;
    notifyListeners();
  }

  void _clearLoading({
    bool auth = false,
    bool dashboard = false,
    bool lectures = false,
    bool attendance = false,
  }) {
    if (auth) _authReady = true;
    if (dashboard) _dashboardLoading = false;
    if (lectures) _lecturesLoading = false;
    if (attendance) _attendanceProcessing = false;
    notifyListeners();
  }

  bool _isSameDay(DateTime left, DateTime right) {
    return left.year == right.year &&
        left.month == right.month &&
        left.day == right.day;
  }

}
