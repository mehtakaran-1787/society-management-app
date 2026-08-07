import 'package:flutter/material.dart';

import '../../models/user_model.dart';

class CustomDrawer extends StatelessWidget {
  final UserModel user;

  const CustomDrawer({
    super.key,
    required this.user,
  });

  Widget tile(
    IconData icon,
    String title,
    VoidCallback onTap,
  ) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        children: [

          UserAccountsDrawerHeader(
            accountName: Text(
              user.name,
            ),

            accountEmail: Text(
              user.email,
            ),

            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(
                user.role == "Admin"
                    ? Icons.admin_panel_settings
                    : user.role == "Resident"
                        ? Icons.home
                        : Icons.security,
                size: 40,
                color: const Color(0xFF1565C0),
              ),
            ),
          ),

          tile(
            Icons.dashboard,
            "Dashboard",
            () {},
          ),

          tile(
            Icons.people,
            "Residents",
            () {},
          ),

          tile(
            Icons.report_problem,
            "Complaints",
            () {},
          ),

          tile(
            Icons.attach_money,
            "Maintenance",
            () {},
          ),

          tile(
            Icons.campaign,
            "Notices",
            () {},
          ),

          tile(
            Icons.person_pin,
            "Visitors",
            () {},
          ),

          tile(
            Icons.bar_chart,
            "Reports",
            () {},
          ),

          tile(
            Icons.settings,
            "Settings",
            () {},
          ),

          const Divider(),

          tile(
            Icons.logout,
            "Logout",
            () {
              Navigator.popUntil(
                context,
                (route) => route.isFirst,
              );
            },
          ),
        ],
      ),
    );
  }
}