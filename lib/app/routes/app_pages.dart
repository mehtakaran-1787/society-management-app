import 'package:flutter/material.dart';

import '../../modules/splash/splash_screen.dart';
import '../../modules/role_selection/role_selection_screen.dart';

import '../../modules/auth/login_screen.dart';
import '../../modules/auth/signup_screen.dart';

import 'app_routes.dart';

class AppPages {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {

      // Splash Screen
      case AppRoutes.splash:
        return MaterialPageRoute(
          builder: (_) => const SplashScreen(),
        );

      // Role Selection
      case AppRoutes.roleSelection:
        return MaterialPageRoute(
          builder: (_) => const RoleSelectionScreen(),
        );

      // Login
      case AppRoutes.login:
        final role = settings.arguments as String;

        return MaterialPageRoute(
          builder: (_) => LoginScreen(
            selectedRole: role,
          ),
        );

      // Signup
      case AppRoutes.signup:
        final role = settings.arguments as String;

        return MaterialPageRoute(
          builder: (_) => SignupScreen(
            selectedRole: role,
          ),
        );

      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(
              title: const Text("Route Error"),
            ),
            body: Center(
              child: Text(
                "No route defined for ${settings.name}",
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ),
        );
    }
  }
}