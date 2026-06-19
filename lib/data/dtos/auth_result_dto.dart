import '../../models/user_model.dart';

class AuthResultDto {
  final bool success;
  final String message;
  final User? user;
  final String? token;
  final Map<String, dynamic> raw;

  const AuthResultDto({
    required this.success,
    required this.message,
    this.user,
    this.token,
    required this.raw,
  });
}
