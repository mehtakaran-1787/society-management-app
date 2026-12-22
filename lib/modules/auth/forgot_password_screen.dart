import 'package:flutter/material.dart';

import '../../app/widgets/custom_button.dart';
import '../../app/widgets/custom_textfield.dart';
import '../../services/auth_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final AuthService _authService = AuthService();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  String? _verifiedEmail;
  bool _isLoading = false;

  bool get _showPasswordFields =>
      _verifiedEmail != null && _verifiedEmail == _emailController.text.trim();

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_handleEmailChanged);
  }

  void _handleEmailChanged() {
    if (_verifiedEmail == null ||
        _verifiedEmail == _emailController.text.trim()) {
      return;
    }

    setState(() {
      _verifiedEmail = null;
      _passwordController.clear();
      _confirmPasswordController.clear();
    });
  }

  Future<void> _continueOrResetPassword() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
    });

    try {
      final email = _emailController.text.trim();

      if (!_showPasswordFields) {
        final exists = await _authService.userExists(email);
        if (!mounted) return;

        setState(() {
          _isLoading = false;
          if (exists) {
            _verifiedEmail = email;
          }
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              exists
                  ? "Account found. Enter your new password."
                  : "No account found with this email.",
            ),
          ),
        );
        return;
      }

      final updated = await _authService.resetPassword(
        email: email,
        password: _passwordController.text,
      );
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      if (!updated) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Could not update the password. Try again."),
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Password changed successfully.")),
      );
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Password reset failed: $error")));
    }
  }

  @override
  void dispose() {
    _emailController
      ..removeListener(_handleEmailChanged)
      ..dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Forgot Password"), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const SizedBox(height: 20),
              const Icon(Icons.lock_reset, size: 64),
              const SizedBox(height: 20),
              const Text(
                "Reset your password",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 30),
              CustomTextField(
                hint: "Email",
                icon: Icons.email,
                controller: _emailController,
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
              if (_showPasswordFields) ...[
                const SizedBox(height: 20),
                CustomTextField(
                  hint: "New Password",
                  icon: Icons.lock,
                  controller: _passwordController,
                  obscureText: true,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Password is required";
                    }
                    if (value.trim().length < 6) {
                      return "Minimum 6 characters";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  hint: "Confirm Password",
                  icon: Icons.lock_outline,
                  controller: _confirmPasswordController,
                  obscureText: true,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Please confirm your password";
                    }
                    if (value.trim() != _passwordController.text.trim()) {
                      return "Passwords do not match";
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 30),
              _isLoading
                  ? const CircularProgressIndicator()
                  : CustomButton(
                      text: _showPasswordFields
                          ? "Change Password"
                          : "Continue",
                      onPressed: _continueOrResetPassword,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
