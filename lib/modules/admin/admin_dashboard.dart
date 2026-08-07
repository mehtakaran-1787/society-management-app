import 'package:flutter/material.dart';

import '../../models/user_model.dart';

import '../../app/widgets/custom_drawer.dart';
import '../../app/widgets/dashboard_card.dart';
import '../../app/widgets/dashboard_header.dart';
import '../../app/widgets/quick_action_card.dart';

class AdminDashboard extends StatefulWidget {
  final UserModel user;

  const AdminDashboard({
    super.key,
    required this.user,
  });

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),

      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1565C0),
        title: const Text(
          "Admin Dashboard",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.notifications,
              color: Colors.white,
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.account_circle,
              color: Colors.white,
            ),
          ),
        ],
      ),

      drawer: CustomDrawer(
        user: widget.user,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            DashboardHeader(
              societyName:
                  widget.user.societyName ?? "Society",
              secretaryName: widget.user.name,
            ),

            const SizedBox(height: 25),

            const Text(
              "Overview",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics:
                  const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 15,
              crossAxisSpacing: 15,
              childAspectRatio: 1.0,
              children: const [

                DashboardCard(
                  title: "Residents",
                  value: "248",
                  icon: Icons.people,
                  color: Colors.blue,
                ),

                DashboardCard(
                  title: "Flats",
                  value: "120",
                  icon: Icons.home_work,
                  color: Colors.green,
                ),

                DashboardCard(
                  title: "Collection",
                  value: "₹2.4L",
                  icon: Icons.currency_rupee,
                  color: Colors.orange,
                ),

                DashboardCard(
                  title: "Pending",
                  value: "18",
                  icon: Icons.pending_actions,
                  color: Colors.red,
                ),

                DashboardCard(
                  title: "Complaints",
                  value: "12",
                  icon: Icons.report_problem,
                  color: Colors.deepOrange,
                ),

                DashboardCard(
                  title: "Visitors",
                  value: "31",
                  icon: Icons.person_pin_circle,
                  color: Colors.purple,
                ),
              ],
            ),

            const SizedBox(height: 30),

            const Text(
              "Quick Actions",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics:
                  const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 15,
              crossAxisSpacing: 15,
              childAspectRatio: 0.75,
              children: [

                QuickActionCard(
                  title: "Residents",
                  icon: Icons.people,
                  color: Colors.blue,
                  onTap: () {},
                ),

                QuickActionCard(
                  title: "Complaints",
                  icon: Icons.report_problem,
                  color: Colors.red,
                  onTap: () {},
                ),

                QuickActionCard(
                  title: "Maintenance",
                  icon: Icons.currency_rupee,
                  color: Colors.green,
                  onTap: () {},
                ),

                QuickActionCard(
                  title: "Notices",
                  icon: Icons.campaign,
                  color: Colors.orange,
                  onTap: () {},
                ),

                QuickActionCard(
                  title: "Visitors",
                  icon: Icons.person_pin,
                  color: Colors.purple,
                  onTap: () {},
                ),

                QuickActionCard(
                  title: "Reports",
                  icon: Icons.bar_chart,
                  color: Colors.teal,
                  onTap: () {},
                ),
              ],
            ),

            const SizedBox(height: 25),
          ],
        ),
      ),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,

        onTap: (index) {
          setState(() {
            currentIndex = index;
          });
        },

        selectedItemColor:
            const Color(0xFF1565C0),

        items: const [

          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: "Home",
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.notifications),
            label: "Notifications",
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: "Settings",
          ),
        ],
      ),
    );
  }
}