import '../../models/attendance_model.dart';

class AttendanceHistoryResultDto {
  final bool success;
  final String message;
  final List<Attendance> attendance;
  final Map<String, dynamic> statistics;
  final Map<String, dynamic> pagination;
  final Map<String, dynamic> raw;

  const AttendanceHistoryResultDto({
    required this.success,
    required this.message,
    required this.attendance,
    required this.statistics,
    required this.pagination,
    required this.raw,
  });
}
