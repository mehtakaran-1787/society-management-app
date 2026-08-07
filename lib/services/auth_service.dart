import '../database/database_helper.dart';
import '../models/user_model.dart';

class AuthService {
  final DatabaseHelper _db = DatabaseHelper.instance;

  // ==========================
  // REGISTER
  // ==========================

  Future<String> registerUser(UserModel user) async {
    final existingUser =
        await _db.getUserByEmail(user.email);

    if (existingUser.isNotEmpty) {
      return "Email already registered";
    }

    try {
      await _db.insertUser(user.toMap());
      return "Success";
    } catch (e) {
      return e.toString();
    }
  }

  // ==========================
  // LOGIN
  // ==========================

  Future<UserModel?> loginUser({
    required String email,
    required String password,
    required String role,
  }) async {
    return await _db.getLoginUser(
      email,
      password,
      role,
    );
  }
}