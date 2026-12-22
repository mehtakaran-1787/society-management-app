import '../database/database_helper.dart';
import '../models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  final DatabaseHelper _db = DatabaseHelper.instance;
  static const String _sessionEmailKey = 'current_user_email';
  static const String _resumeSessionKey = 'resume_session_on_launch_v2';
  static const String _legacyResumeSessionKey = 'resume_session_on_launch';

  // ==========================
  // REGISTER
  // ==========================

  Future<String> registerUser(UserModel user) async {
    final existingUser = await _db.getUserByEmail(user.email);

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
    final user = await _db.getLoginUser(email.trim(), password.trim(), role);
    if (user != null) {
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_resumeSessionKey);
      await preferences.remove(_legacyResumeSessionKey);
      final saved = await preferences.setString(_sessionEmailKey, user.email);
      if (!saved) {
        throw StateError('Unable to save the login session.');
      }
    }
    return user;
  }

  Future<void> requestSessionRestoreOnNextLaunch() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setBool(_resumeSessionKey, true);
    if (!saved) {
      throw StateError('Unable to save the session restore request.');
    }
  }

  Future<void> clearSessionRestoreRequest() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_resumeSessionKey);
    await preferences.remove(_legacyResumeSessionKey);
  }

  Future<UserModel?> consumeSessionRestoreRequest() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_legacyResumeSessionKey);
    if (preferences.getBool(_resumeSessionKey) != true) {
      return null;
    }

    final email = preferences.getString(_sessionEmailKey);
    UserModel? user;

    if (email != null && email.isNotEmpty) {
      final users = await _db.getUserByEmail(email);
      if (users.isNotEmpty) {
        user = UserModel.fromMap(users.first);
      }
    }

    if (user == null) {
      // Restore sessions created before the email preference was introduced.
      final userId = await _db.getSessionUserId();
      if (userId != null) {
        user = await _db.getUserById(userId);
      }
    }

    await preferences.remove(_resumeSessionKey);
    if (user == null) {
      await preferences.remove(_sessionEmailKey);
      await _db.clearSession();
    }
    return user;
  }

  Future<void> logoutUser() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_sessionEmailKey);
    await preferences.remove(_resumeSessionKey);
    await preferences.remove(_legacyResumeSessionKey);
    await _db.clearSession();
  }

  Future<void> updateProfile(UserModel user) async {
    final userId = user.id;
    if (userId == null) {
      throw StateError('Cannot update a profile without a user ID.');
    }

    final existingUser = await _db.getUserById(userId);
    if (existingUser == null) {
      throw StateError('The account no longer exists.');
    }

    final email = user.email.trim();
    final usersWithEmail = await _db.getUserByEmail(email);
    if (usersWithEmail.any((existing) => existing['id'] != userId)) {
      throw StateError('That email address is already registered.');
    }

    user.email = email;
    user.name = user.name.trim();
    user.mobile = user.mobile.trim();
    final changedRows = await _db.updateUser(user);
    if (changedRows != 1) {
      throw StateError('The profile could not be saved.');
    }

    final preferences = await SharedPreferences.getInstance();
    if (preferences.getString(_sessionEmailKey) == existingUser.email &&
        email != existingUser.email) {
      final saved = await preferences.setString(_sessionEmailKey, email);
      if (!saved) {
        throw StateError(
          'Profile saved, but the active session was not updated.',
        );
      }
    }
  }

  Future<bool> userExists(String email) async {
    final users = await _db.getUserByEmail(email.trim());
    return users.isNotEmpty;
  }

  Future<bool> resetPassword({
    required String email,
    required String password,
  }) async {
    final normalizedPassword = password.trim();
    if (normalizedPassword.length < 6) {
      throw ArgumentError('Password must be at least 6 characters long.');
    }

    final updatedRows = await _db.updatePasswordByEmail(
      email.trim(),
      normalizedPassword,
    );
    return updatedRows == 1;
  }
}
