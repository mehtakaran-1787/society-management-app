import 'package:flutter/material.dart';

import 'user_avatar.dart';
import '../routes/app_routes.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/admin_data_service.dart';
import '../../modules/admin/admin_management_screen.dart';
import '../../modules/admin/admin_notifications_screen.dart';
import '../../modules/admin/admin_reports_screen.dart';
import '../../modules/profile/profile_screen.dart';

class CustomDrawer extends StatelessWidget {
  final UserModel user;
  final VoidCallback? onNotificationsRead;

  const CustomDrawer({super.key, required this.user, this.onNotificationsRead});

  Widget tile(IconData icon, String title, VoidCallback onTap) {
    return ListTile(leading: Icon(icon), title: Text(title), onTap: onTap);
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(user.name),

            accountEmail: Text(user.email),

            currentAccountPicture: UserAvatar(
              user: user,
              radius: 32,
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF1565C0),
            ),
          ),

          tile(Icons.dashboard, "Dashboard", () => Navigator.pop(context)),

          tile(Icons.notifications, "Notifications", () async {
            final navigator = Navigator.of(context);
            Navigator.pop(context);
            await navigator.push<void>(
              MaterialPageRoute(
                builder: (_) => AdminNotificationsScreen(admin: user),
              ),
            );
            onNotificationsRead?.call();
          }),

          tile(
            Icons.people,
            "Residents",
            () => _openSection(context, AdminSection.residents),
          ),
          tile(
            Icons.shield_outlined,
            "Security Guards",
            () => _openSection(context, AdminSection.securityGuards),
          ),

          tile(
            Icons.report_problem,
            "Complaints",
            () => _openSection(context, AdminSection.complaints),
          ),

          tile(
            Icons.attach_money,
            "Maintenance",
            () => _openSection(context, AdminSection.maintenance),
          ),

          tile(
            Icons.campaign,
            "Notices",
            () => _openSection(context, AdminSection.notices),
          ),

          tile(
            Icons.person_pin,
            "Visitors",
            () => _openSection(context, AdminSection.visitors),
          ),

          tile(Icons.bar_chart, "Reports", () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AdminReportsScreen(admin: user),
              ),
            );
          }),

          tile(Icons.person_outline, "My Profile", () {
            Navigator.pop(context);
            Navigator.push<void>(
              context,
              MaterialPageRoute(builder: (_) => ProfileScreen(user: user)),
            );
          }),

          const Divider(),

          tile(Icons.logout, "Logout", () async {
            await AuthService().logoutUser();
            if (!context.mounted) return;
            Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.roleSelection,
              (route) => false,
            );
          }),
        ],
      ),
    );
  }

  void _openSection(BuildContext context, AdminSection section) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminManagementScreen(admin: user, section: section),
      ),
    );
  }
}
