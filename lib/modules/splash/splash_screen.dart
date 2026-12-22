import 'dart:async';
import 'package:flutter/material.dart';
import '../../app/widgets/session_exit_handler.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../admin/admin_dashboard.dart';
import '../resident/resident_dashboard.dart';
import '../role_selection/role_selection_screen.dart';
import '../security/security_dashboard.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthService _authService = AuthService();
  Timer? _startupTimer;
  String? _startupError;

  @override
  void initState() {
    super.initState();
    _startupTimer = Timer(const Duration(seconds: 3), _restoreSession);
  }

  Future<void> _restoreSession() async {
    try {
      final user = await _authService.consumeSessionRestoreRequest();
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(
          builder: (_) =>
              user == null ? const RoleSelectionScreen() : _dashboardFor(user),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _startupError = 'Unable to restore your session: $error';
      });
    }
  }

  Widget _dashboardFor(UserModel user) {
    switch (user.role) {
      case 'Admin':
        return SessionExitHandler(child: AdminDashboard(user: user));
      case 'Resident':
        return SessionExitHandler(child: ResidentDashboard(user: user));
      case 'Security Guard':
        return SessionExitHandler(child: SecurityDashboard(user: user));
      default:
        return const RoleSelectionScreen();
    }
  }

  @override
  void dispose() {
    _startupTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1565C0), Color(0xFF26A69A)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(),

              // Logo Container
              Container(
                height: 130,
                width: 130,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.apartment_rounded,
                  size: 70,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 25),

              const Text(
                "Society Connect",
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1,
                ),
              ),

              const SizedBox(height: 8),

              const Text(
                "Smart Community Management",
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.white70,
                  letterSpacing: 0.5,
                ),
              ),

              const SizedBox(height: 40),

              // Role Icons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _roleIcon(Icons.admin_panel_settings, "Admin"),

                  const SizedBox(width: 30),

                  _roleIcon(Icons.home, "Resident"),

                  const SizedBox(width: 30),

                  _roleIcon(Icons.security, "Guard"),
                ],
              ),

              const Spacer(),

              if (_startupError == null)
                const CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 3,
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    _startupError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                TextButton(
                  onPressed: _restoreSession,
                  child: const Text(
                    'Retry',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],

              const SizedBox(height: 20),

              const Text(
                "Version 1.0.0",
                style: TextStyle(color: Colors.white60, fontSize: 12),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roleIcon(IconData icon, String title) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 32),
        const SizedBox(height: 5),
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 12)),
      ],
    );
  }
}
