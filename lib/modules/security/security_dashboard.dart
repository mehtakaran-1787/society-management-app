import 'package:flutter/material.dart';

import '../../models/user_model.dart';

class SecurityDashboard extends StatelessWidget {
  final UserModel user;

  const SecurityDashboard({
    super.key,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),

      // =====================================================
      // APP BAR
      // =====================================================

      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1565C0),

        leading: Builder(
          builder: (context) {
            return IconButton(
              icon: const Icon(
                Icons.menu,
                color: Colors.white,
                size: 28,
              ),
              onPressed: () {
                Scaffold.of(context).openDrawer();
              },
            );
          },
        ),

        title: Text(
          user.societyName?.isNotEmpty == true
              ? user.societyName!
              : "Society Name",
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),

        centerTitle: true,

        actions: [
          Stack(
            children: [
              IconButton(
                onPressed: () {},
                icon: const Icon(
                  Icons.notifications_none,
                  color: Colors.white,
                  size: 29,
                ),
              ),

              Positioned(
                right: 7,
                top: 5,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  child: const Text(
                    "2",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),

      // =====================================================
      // DRAWER
      // =====================================================

      drawer: _buildDrawer(context),

      // =====================================================
      // BODY
      // =====================================================

      body: SingleChildScrollView(
        child: Column(
          children: [

            // =================================================
            // BLUE HEADER
            // =================================================

            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                24,
                18,
                24,
                24,
              ),
              decoration: const BoxDecoration(
                color: Color(0xFF1565C0),
              ),
              child: Row(
                children: [

                  // Profile
                  Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(
                        color: Colors.white,
                        width: 3,
                      ),
                    ),
                    child: const Icon(
                      Icons.security,
                      size: 48,
                      color: Color(0xFF1565C0),
                    ),
                  ),

                  const SizedBox(width: 18),

                  // Welcome
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [

                        const Text(
                          "Welcome,",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          user.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 4),

                        const Text(
                          "Gate No. 1",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Shield
                  const Icon(
                    Icons.verified_user_outlined,
                    size: 75,
                    color: Colors.white24,
                  ),
                ],
              ),
            ),

            // =================================================
            // TODAY'S OVERVIEW
            // =================================================

            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(
                16,
                18,
                16,
                22,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [

                  const Text(
                    "Today's Overview",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF202124),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 2 X 2 GRID
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics:
                        const NeverScrollableScrollPhysics(),

                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,

                    childAspectRatio: 1.55,

                    children: [

                      _overviewCard(
                        icon: Icons.people,
                        iconColor:
                            const Color(0xFF1976D2),
                        backgroundColor:
                            const Color(0xFFEAF3FF),
                        value: "25",
                        title: "Visitors Today",
                      ),

                      _overviewCard(
                        icon: Icons.login,
                        iconColor:
                            const Color(0xFF00A65A),
                        backgroundColor:
                            const Color(0xFFEAF9F0),
                        value: "18",
                        title: "Entries",
                      ),

                      _overviewCard(
                        icon: Icons.logout,
                        iconColor:
                            const Color(0xFFF57C00),
                        backgroundColor:
                            const Color(0xFFFFF5E5),
                        value: "7",
                        title: "Exits",
                      ),

                      _overviewCard(
                        icon: Icons.business,
                        iconColor:
                            const Color(0xFF6A4BC3),
                        backgroundColor:
                            const Color(0xFFF2EDFF),
                        value: "120",
                        title: "Total Flats",
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // =================================================
            // DIVIDER
            // =================================================

            const Divider(
              height: 1,
              thickness: 1,
            ),

            // =================================================
            // QUICK ACTIONS
            // =================================================

            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(
                16,
                18,
                16,
                25,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [

                  const Text(
                    "Quick Actions",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF202124),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 2 X 2 GRID
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics:
                        const NeverScrollableScrollPhysics(),

                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,

                    childAspectRatio: 1.55,

                    children: [

                      _actionCard(
                        icon: Icons.person_add,
                        iconColor:
                            const Color(0xFF1976D2),
                        title: "Visitor Entry",
                        onTap: () {},
                      ),

                      _actionCard(
                        icon: Icons.person_remove,
                        iconColor:
                            const Color(0xFF00965E),
                        title: "Visitor Exit",
                        onTap: () {},
                      ),

                      _actionCard(
                        icon: Icons.people,
                        iconColor:
                            const Color(0xFF4B35B8),
                        title: "Residents",
                        onTap: () {},
                      ),

                      _actionCard(
                        icon: Icons.phone,
                        iconColor:
                            const Color(0xFFE53935),
                        title: "Emergency Call",
                        onTap: () {},
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // OVERVIEW CARD
  // =========================================================

  Widget _overviewCard({
    required IconData icon,
    required Color iconColor,
    required Color backgroundColor,
    required String value,
    required String title,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.black12,
          width: 0.5,
        ),
      ),
      child: Row(
        children: [

          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(
                alpha: 0.65,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 27,
              color: iconColor,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment.center,
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [

                Text(
                  value,
                  style: TextStyle(
                    color: iconColor,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF303030),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // QUICK ACTION CARD
  // =========================================================

  Widget _actionCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),

      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Colors.black12,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: 0.03,
              ),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [

            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: iconColor.withValues(
                  alpha: 0.10,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: iconColor,
                size: 25,
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF202124),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // DRAWER
  // =========================================================

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [

          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(
              color: Color(0xFF1565C0),
            ),

            accountName: Text(
              user.name,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),

            accountEmail: Text(
              user.email,
            ),

            currentAccountPicture:
                const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(
                Icons.security,
                size: 38,
                color: Color(0xFF1565C0),
              ),
            ),
          ),

          ListTile(
            leading: const Icon(
              Icons.dashboard,
              color: Color(0xFF1565C0),
            ),
            title: const Text("Dashboard"),
            onTap: () {
              Navigator.pop(context);
            },
          ),

          ListTile(
            leading: const Icon(Icons.login),
            title: const Text("Visitor Entry"),
            onTap: () {
              Navigator.pop(context);
            },
          ),

          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text("Visitor Exit"),
            onTap: () {
              Navigator.pop(context);
            },
          ),

          ListTile(
            leading: const Icon(Icons.people),
            title: const Text("Residents"),
            onTap: () {
              Navigator.pop(context);
            },
          ),

          ListTile(
            leading: const Icon(Icons.history),
            title: const Text("Visitor History"),
            onTap: () {
              Navigator.pop(context);
            },
          ),

          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text("Notifications"),
            onTap: () {
              Navigator.pop(context);
            },
          ),

          const Divider(),

          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text("Settings"),
            onTap: () {
              Navigator.pop(context);
            },
          ),

          ListTile(
            leading: const Icon(
              Icons.logout,
              color: Colors.red,
            ),
            title: const Text("Logout"),
            onTap: () {
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}