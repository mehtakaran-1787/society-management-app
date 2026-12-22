import 'package:flutter/material.dart';

import '../../app/widgets/custom_button.dart';
import '../../app/widgets/custom_textfield.dart';
import '../../app/widgets/session_exit_handler.dart';

import '../../models/user_model.dart';
import '../../services/auth_service.dart';

import '../admin/admin_dashboard.dart';
import '../resident/resident_dashboard.dart';
import '../security/security_dashboard.dart';

import 'forgot_password_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  final String selectedRole;

  const LoginScreen({super.key, required this.selectedRole});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final AuthService _authService = AuthService();

  final TextEditingController emailController = TextEditingController();

  final TextEditingController passwordController = TextEditingController();

  bool isLoading = false;

  Future<void> loginUser() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      isLoading = true;
    });

    UserModel? user;
    try {
      user = await _authService.loginUser(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
        role: widget.selectedRole,
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Login failed: $error")));
      return;
    }

    if (!mounted) return;
    setState(() {
      isLoading = false;
    });

    final authenticatedUser = user;
    if (authenticatedUser != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Login Successful")));

      if (widget.selectedRole == "Admin") {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => SessionExitHandler(
              child: AdminDashboard(user: authenticatedUser),
            ),
          ),
          (route) => false,
        );
      } else if (widget.selectedRole == "Resident") {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => SessionExitHandler(
              child: ResidentDashboard(user: authenticatedUser),
            ),
          ),
          (route) => false,
        );
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => SessionExitHandler(
              child: SecurityDashboard(user: authenticatedUser),
            ),
          ),
          (route) => false,
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invalid Email, Password or Role")),
      );
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Login"), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const SizedBox(height: 20),

              CircleAvatar(
                radius: 45,
                child: Icon(
                  widget.selectedRole == "Admin"
                      ? Icons.admin_panel_settings
                      : widget.selectedRole == "Resident"
                      ? Icons.home
                      : Icons.security,
                  size: 45,
                ),
              ),

              const SizedBox(height: 20),

              Text(
                "Login as ${widget.selectedRole}",
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 30),

              CustomTextField(
                hint: "Email",
                icon: Icons.email,
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Email is required";
                  }

                  if (!RegExp(
                    r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                  ).hasMatch(value.trim())) {
                    return "Enter valid email";
                  }

                  return null;
                },
              ),

              const SizedBox(height: 20),

              CustomTextField(
                hint: "Password",
                icon: Icons.lock,
                controller: passwordController,
                obscureText: true,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Password is required";
                  }

                  if (value.length < 6) {
                    return "Minimum 6 characters";
                  }

                  return null;
                },
              ),

              const SizedBox(height: 30),

              isLoading
                  ? const CircularProgressIndicator()
                  : CustomButton(text: "Login", onPressed: loginUser),

              const SizedBox(height: 15),

              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          SignupScreen(selectedRole: widget.selectedRole),
                    ),
                  );
                },
                child: const Text("Don't have an account? Sign Up"),
              ),

              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ForgotPasswordScreen(),
                    ),
                  );
                },
                child: const Text("Forgot Password ?"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
