import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../data/dtos/attendance_history_result_dto.dart';
import '../../data/dtos/attendance_mark_result_dto.dart';
import '../../data/dtos/auth_result_dto.dart';
import '../../data/dtos/lectures_result_dto.dart';
import '../../models/attendance_model.dart';
import '../../models/lecture_model.dart';
import '../../models/user_model.dart';
import '../../services/api_service.dart';

class AppRepository {
  static const String manualAttendanceKey = 'manual_attendance';
  static const String presentKey = 'attendance_present_count';
  static const String totalKey = 'attendance_total_count';
  static const String percentageKey = 'attendance_percentage';

  Future<bool> isLoggedIn() => ApiService.isLoggedIn();

  Future<User?> getStoredUser() => ApiService.getStoredUser();

  Future<void> logout() => ApiService.logout();

  Future<AuthResultDto> login({
    required String email,
    required String password,
  }) async {
    final result = await ApiService.login(email: email, password: password);
    final data = _safeMap(result['data']);
    final payload = _safeMap(data?['data']);
    final userMap = _safeMap(payload?['user']);
    final tokenValue = payload?['token'];
    final token = tokenValue is String ? tokenValue : null;
    final user = userMap == null ? null : User.fromJson(userMap);
    return AuthResultDto(
      success: result['success'] == true,
      message: _message(result),
      user: user,
      token: token,
      raw: result,
    );
  }

  Future<AuthResultDto> register({
    required String name,
    required String email,
    required String password,
    required String employeeId,
    required String role,
    required String department,
    String? userClass,
    String? section,
  }) async {
    final result = await ApiService.register(
      name: name,
      email: email,
      password: password,
      employeeId: employeeId,
      role: role,
      department: department,
      userClass: userClass,
      section: section,
    );
    final data = _safeMap(result['data']);
    final payload = _safeMap(data?['data']);
    final userMap = _safeMap(payload?['user']);
    final tokenValue = payload?['token'];
    final token = tokenValue is String ? tokenValue : null;
    final user = userMap == null ? null : User.fromJson(userMap);
    return AuthResultDto(
      success: result['success'] == true,
      message: _message(result),
      user: user,
      token: token,
      raw: result,
    );
  }

  Future<LecturesResultDto> getStudentLectures({
    int page = 1,
    int limit = 10,
    String? date,
  }) async {
    final result = await ApiService.getStudentLectures(
      page: page,
      limit: limit,
      date: date,
    );
    final lectures = <Lecture>[];
    final lectureList = result['lectures'];
    if (lectureList is List) {
      for (final item in lectureList) {
        final map = _safeMap(item);
        if (map != null) {
          lectures.add(Lecture.fromJson(map));
        }
      }
    }
    return LecturesResultDto(
      success: result['success'] == true,
      message: _message(result),
      lectures: lectures,
      pagination: _safeMap(result['pagination']) ?? <String, dynamic>{},
      raw: result,
    );
  }

  Future<AttendanceMarkResultDto> markAttendance({
    required String qrData,
  }) async {
    final result = await ApiService.markAttendance(qrData: qrData);
    final attendanceMap = _safeMap(result['attendance']);
    final lectureMap = _safeMap(result['lecture']) ?? <String, dynamic>{};
    return AttendanceMarkResultDto(
      success: result['success'] == true,
      message: _message(result),
      attendance: attendanceMap == null ? null : Attendance.fromJson(attendanceMap),
      lecture: lectureMap,
      raw: result,
    );
  }

  Future<AttendanceHistoryResultDto> getStudentAttendance({
    int page = 1,
    int limit = 20,
    String? startDate,
    String? endDate,
    String? subject,
  }) async {
    final result = await ApiService.getStudentAttendance(
      page: page,
      limit: limit,
      startDate: startDate,
      endDate: endDate,
      subject: subject,
    );
    final attendance = <Attendance>[];
    final attendanceList = _safeList(result['attendance']);
    if (attendanceList != null) {
      for (final item in attendanceList) {
        final map = _safeMap(item);
        if (map != null) {
          attendance.add(Attendance.fromJson(map));
        }
      }
    }
    return AttendanceHistoryResultDto(
      success: result['success'] == true,
      message: _message(result),
      attendance: attendance,
      statistics: _safeMap(result['statistics']) ?? <String, dynamic>{},
      pagination: _safeMap(result['pagination']) ?? <String, dynamic>{},
      raw: result,
    );
  }

  Future<Map<String, int>> loadSavedAttendanceValues() async {
    final prefs = await SharedPreferences.getInstance();
    return <String, int>{
      presentKey: prefs.getInt(presentKey) ?? 0,
      totalKey: prefs.getInt(totalKey) ?? 0,
      percentageKey: prefs.getInt(percentageKey) ?? 0,
    };
  }

  Future<List<Attendance>> loadLocalAttendance() async {
    final prefs = await SharedPreferences.getInstance();
    final storedAttendance = prefs.getStringList(manualAttendanceKey) ?? <String>[];
    final result = <Attendance>[];
    for (final item in storedAttendance) {
      try {
        final decoded = jsonDecode(item);
        final map = _safeMap(decoded);
        if (map != null) {
          result.add(Attendance.fromJson(map));
        }
      } catch (_) {
        continue;
      }
    }
    return result;
  }

  Future<void> saveLocalAttendance(Attendance attendance) async {
    final prefs = await SharedPreferences.getInstance();
    final storedAttendance = prefs.getStringList(manualAttendanceKey) ?? <String>[];
    storedAttendance.insert(0, jsonEncode(attendance.toJson()));
    if (storedAttendance.length > 20) {
      storedAttendance.removeRange(20, storedAttendance.length);
    }
    await prefs.setStringList(manualAttendanceKey, storedAttendance);
  }

  Future<void> saveAttendanceSnapshot({
    required int presentClasses,
    required int totalClasses,
    required int attendancePercentage,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(presentKey, presentClasses);
    await prefs.setInt(totalKey, totalClasses);
    await prefs.setInt(percentageKey, attendancePercentage);
  }

  Future<void> clearCachedAttendance() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(manualAttendanceKey);
    await prefs.remove(presentKey);
    await prefs.remove(totalKey);
    await prefs.remove(percentageKey);
  }

  Future<Map<String, dynamic>> getProfile() => ApiService.getUserProfile();

  Map<String, dynamic>? _safeMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }

  List<dynamic>? _safeList(dynamic value) {
    if (value is List) return value;
    return null;
  }

  String _message(Map<String, dynamic> result) {
    final message = result['message'];
    if (message is String && message.isNotEmpty) return message;
    return 'Request failed';
  }
}
