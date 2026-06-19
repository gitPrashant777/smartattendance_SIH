import '../../models/lecture_model.dart';

class LecturesResultDto {
  final bool success;
  final String message;
  final List<Lecture> lectures;
  final Map<String, dynamic> pagination;
  final Map<String, dynamic> raw;

  const LecturesResultDto({
    required this.success,
    required this.message,
    required this.lectures,
    required this.pagination,
    required this.raw,
  });
}
