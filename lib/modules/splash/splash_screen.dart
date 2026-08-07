import 'dart:async';
import 'package:flutter/material.dart';
import '../../app/routes/app_routes.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {

  @override
  void initState() {
    super.initState();

    Timer(const Duration(seconds: 3), () {

      // Navigate to Role Selection Screen
      Navigator.pushReplacementNamed(
  context,
  AppRoutes.roleSelection,
);

    });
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
            colors: [
              Color(0xFF1565C0),
              Color(0xFF26A69A),
            ],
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

                  _roleIcon(
                    Icons.admin_panel_settings,
                    "Admin",
                  ),

                  const SizedBox(width: 30),

                  _roleIcon(
                    Icons.home,
                    "Resident",
                  ),

                  const SizedBox(width: 30),

                  _roleIcon(
                    Icons.security,
                    "Guard",
                  ),
                ],
              ),

              const Spacer(),

              const CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
              ),

              const SizedBox(height: 20),

              const Text(
                "Version 1.0.0",
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                ),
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
        Icon(
          icon,
          color: Colors.white,
          size: 32,
        ),
        const SizedBox(height: 5),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}