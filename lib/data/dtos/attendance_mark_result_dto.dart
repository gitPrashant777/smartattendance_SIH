import '../../models/attendance_model.dart';

class AttendanceMarkResultDto {
  final bool success;
  final String message;
  final Attendance? attendance;
  final Map<String, dynamic> lecture;
  final Map<String, dynamic> raw;

  const AttendanceMarkResultDto({
    required this.success,
    required this.message,
    this.attendance,
    required this.lecture,
    required this.raw,
  });
}
