import 'package:flutter/material.dart';

class ResidentDrawer extends StatelessWidget {
  const ResidentDrawer({super.key});

  Widget drawerItem(
      IconData icon,
      String title,
      VoidCallback onTap,
      ) {
    return ListTile(
      leading: Icon(icon, color: Colors.blue),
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
            decoration: const BoxDecoration(
              color: Color(0xFF1565C0),
            ),
            accountName: const Text(
              "Resident Name",
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            accountEmail: const Text(
              "Flat A-101",
            ),
            currentAccountPicture:
                const CircleAvatar(
              child: Icon(
                Icons.person,
                size: 40,
              ),
            ),
          ),

          drawerItem(
            Icons.dashboard,
            "Dashboard",
            () {},
          ),

          drawerItem(
            Icons.currency_rupee,
            "Maintenance",
            () {},
          ),

          drawerItem(
            Icons.report_problem,
            "Complaints",
            () {},
          ),

          drawerItem(
            Icons.people,
            "Visitors",
            () {},
          ),

          drawerItem(
            Icons.campaign,
            "Notices",
            () {},
          ),

          drawerItem(
            Icons.person,
            "Profile",
            () {},
          ),

          drawerItem(
            Icons.settings,
            "Settings",
            () {},
          ),

          const Divider(),

          drawerItem(
            Icons.logout,
            "Logout",
            () {},
          ),
        ],
      ),
    );
  }
}