import 'package:flutter/material.dart';

import '../../app/widgets/custom_button.dart';
import '../../app/widgets/custom_textfield.dart';

import '../../models/user_model.dart';
import '../../services/auth_service.dart';

class SignupScreen extends StatefulWidget {
  final String selectedRole;

  const SignupScreen({super.key, required this.selectedRole});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();

  final AuthService _authService = AuthService();

  bool isLoading = false;

  // =========================================================
  // COMMON FIELDS
  // =========================================================

  final TextEditingController nameController = TextEditingController();

  final TextEditingController emailController = TextEditingController();

  final TextEditingController mobileController = TextEditingController();

  final TextEditingController passwordController = TextEditingController();

  final TextEditingController confirmPasswordController =
      TextEditingController();

  // =========================================================
  // SOCIETY
  // =========================================================

  final TextEditingController societyNameController = TextEditingController();

  // =========================================================
  // RESIDENT
  // =========================================================

  final TextEditingController flatNoController = TextEditingController();

  final TextEditingController wingController = TextEditingController();

  final TextEditingController memberCountController = TextEditingController();

  // =========================================================
  // SECURITY GUARD
  // =========================================================

  final TextEditingController employeeIdController = TextEditingController();

  // =========================================================
  // ADMIN
  // =========================================================

  final TextEditingController secretaryIdController = TextEditingController();

  // =========================================================
  // REGISTER USER
  // =========================================================

  Future<void> registerUser() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      isLoading = true;
    });

    // ---------------------------------------------------------
    // CREATE USER MODEL
    // ---------------------------------------------------------

    final user = UserModel(
      name: nameController.text.trim(),
      email: emailController.text.trim(),
      mobile: mobileController.text.trim(),
      password: passwordController.text.trim(),
      role: widget.selectedRole,

      // Society Name
      societyName: societyNameController.text.trim(),

      // Admin
      secretaryId: widget.selectedRole == "Admin"
          ? secretaryIdController.text.trim()
          : null,

      // Resident
      flatNo: widget.selectedRole == "Resident"
          ? flatNoController.text.trim()
          : null,

      wing: widget.selectedRole == "Resident"
          ? wingController.text.trim()
          : null,

      memberCount: widget.selectedRole == "Resident"
          ? int.parse(memberCountController.text.trim())
          : 1,

      // Security Guard
      employeeId: widget.selectedRole == "Security Guard"
          ? employeeIdController.text.trim()
          : null,
    );

    try {
      final result = await _authService.registerUser(user);

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      if (result == "Success") {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Registration Successful"),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Registration failed: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // =========================================================
  // DISPOSE
  // =========================================================

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    mobileController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();

    societyNameController.dispose();

    flatNoController.dispose();
    wingController.dispose();
    memberCountController.dispose();

    employeeIdController.dispose();

    secretaryIdController.dispose();

    super.dispose();
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Sign Up"), centerTitle: true),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Form(
          key: _formKey,

          child: Column(
            children: [
              // =================================================
              // TITLE
              // =================================================
              Text(
                "Register as ${widget.selectedRole}",
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 25),

              // =================================================
              // FULL NAME
              // =================================================
              CustomTextField(
                hint: "Full Name",
                icon: Icons.person,
                controller: nameController,

                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Name is required";
                  }

                  return null;
                },
              ),

              const SizedBox(height: 15),

              // =================================================
              // EMAIL
              // =================================================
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

              const SizedBox(height: 15),

              // =================================================
              // MOBILE
              // =================================================
              CustomTextField(
                hint: "Mobile Number",
                icon: Icons.phone,
                controller: mobileController,
                keyboardType: TextInputType.phone,

                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Mobile number required";
                  }

                  if (!RegExp(r'^[0-9]{10}$').hasMatch(value.trim())) {
                    return "Enter valid 10 digit mobile number";
                  }

                  return null;
                },
              ),

              const SizedBox(height: 15),

              // =================================================
              // SOCIETY NAME
              // =================================================
              //
              // NOW SHOWN FOR:
              // Admin
              // Resident
              // Security Guard
              //
              // =================================================
              CustomTextField(
                hint: "Society Name",
                icon: Icons.location_city,
                controller: societyNameController,

                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Society name is required";
                  }

                  return null;
                },
              ),

              const SizedBox(height: 15),

              // =================================================
              // RESIDENT FIELDS
              // =================================================
              if (widget.selectedRole == "Resident") ...[
                CustomTextField(
                  hint: "Flat Number",
                  icon: Icons.home,
                  controller: flatNoController,

                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Flat number required";
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 15),

                CustomTextField(
                  hint: "Wing / Block",
                  icon: Icons.apartment,
                  controller: wingController,

                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Wing required";
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 15),

                CustomTextField(
                  hint: "Total Number of Members",
                  icon: Icons.people_outline,
                  controller: memberCountController,
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final memberCount = int.tryParse(value?.trim() ?? '');
                    if (memberCount == null || memberCount < 1) {
                      return "Enter at least 1 member";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 15),
              ],

              // =================================================
              // SECURITY GUARD FIELDS
              // =================================================
              if (widget.selectedRole == "Security Guard") ...[
                CustomTextField(
                  hint: "Employee ID",
                  icon: Icons.badge,
                  controller: employeeIdController,

                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Employee ID required";
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 15),
              ],

              // =================================================
              // ADMIN FIELDS
              // =================================================
              if (widget.selectedRole == "Admin") ...[
                CustomTextField(
                  hint: "Secretary ID",
                  icon: Icons.admin_panel_settings,
                  controller: secretaryIdController,

                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Secretary ID required";
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 15),
              ],

              // =================================================
              // PASSWORD
              // =================================================
              CustomTextField(
                hint: "Password",
                icon: Icons.lock,
                controller: passwordController,
                obscureText: true,

                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return "Password required";
                  }

                  if (value.length < 6) {
                    return "Minimum 6 characters";
                  }

                  return null;
                },
              ),

              const SizedBox(height: 15),

              // =================================================
              // CONFIRM PASSWORD
              // =================================================
              CustomTextField(
                hint: "Confirm Password",
                icon: Icons.lock_outline,
                controller: confirmPasswordController,
                obscureText: true,

                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return "Confirm password";
                  }

                  if (value != passwordController.text) {
                    return "Passwords do not match";
                  }

                  return null;
                },
              ),

              const SizedBox(height: 30),

              // =================================================
              // REGISTER BUTTON
              // =================================================
              isLoading
                  ? const CircularProgressIndicator()
                  : CustomButton(
                      text: "Create Account",
                      onPressed: registerUser,
                    ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
