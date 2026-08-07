import 'package:flutter/material.dart';

import '../../models/user_model.dart';

class ResidentDashboard extends StatelessWidget {
  final UserModel user;

  const ResidentDashboard({
    super.key,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    final String societyName =
        user.societyName?.isNotEmpty == true
            ? user.societyName!
            : "Green Valley Society";

    final String flatNumber =
        user.flatNo?.isNotEmpty == true
            ? user.flatNo!
            : "Not Assigned";

    final String wing =
        user.wing?.isNotEmpty == true
            ? user.wing!
            : "";

    final String flatDisplay =
        wing.isNotEmpty ? "$flatNumber, $wing" : flatNumber;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),

      // =========================================================
      // DRAWER
      // =========================================================

      drawer: _buildDrawer(
        context,
        societyName,
      ),

      // =========================================================
      // APP BAR
      // =========================================================

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,

        leading: Builder(
          builder: (context) {
            return IconButton(
              icon: const Icon(
                Icons.menu,
                color: Color(0xFF263238),
              ),
              onPressed: () {
                Scaffold.of(context).openDrawer();
              },
            );
          },
        ),

        title: Text(
          societyName,
          style: const TextStyle(
            color: Color(0xFF263238),
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),

        centerTitle: true,

        actions: [
          IconButton(
            icon: const Icon(
              Icons.notifications_none,
              color: Color(0xFF263238),
            ),
            onPressed: () {
              _showMessage(
                context,
                "Notifications",
              );
            },
          ),
        ],
      ),

      // =========================================================
      // BODY
      // =========================================================

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            16,
            12,
            16,
            25,
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [

              // =================================================
              // RESIDENT HEADER
              // =================================================

              _buildResidentHeader(
                context,
                user,
                flatDisplay,
              ),

              const SizedBox(height: 28),

              // =================================================
              // OVERVIEW TITLE
              // =================================================

              const Text(
                "Overview",
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF263238),
                ),
              ),

              const SizedBox(height: 14),

              // =================================================
              // OVERVIEW CARDS
              // =================================================

              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.25,
                shrinkWrap: true,
                physics:
                    const NeverScrollableScrollPhysics(),
                children: [

                  _OverviewCard(
                    title: "Maintenance Due",
                    value: "₹2,500",
                    subtitle: "Current Month",
                    icon: Icons.currency_rupee,
                    iconColor:
                        const Color(0xFF16A085),
                    backgroundColor:
                        const Color(0xFFE8F8F3),
                    onTap: () {
                      _showMessage(
                        context,
                        "Maintenance section",
                      );
                    },
                  ),

                  _OverviewCard(
                    title: "Active Complaints",
                    value: "2",
                    subtitle: "Open Complaints",
                    icon: Icons.report_problem_outlined,
                    iconColor:
                        const Color(0xFF3F8CFF),
                    backgroundColor:
                        const Color(0xFFEAF3FF),
                    onTap: () {
                      _showMessage(
                        context,
                        "Complaints section",
                      );
                    },
                  ),

                  _OverviewCard(
                    title: "New Notices",
                    value: "4",
                    subtitle: "Unread Notices",
                    icon: Icons.notifications_active_outlined,
                    iconColor:
                        const Color(0xFFFF9800),
                    backgroundColor:
                        const Color(0xFFFFF5E6),
                    onTap: () {
                      _showMessage(
                        context,
                        "Notices section",
                      );
                    },
                  ),

                  _OverviewCard(
                    title: "Upcoming Events",
                    value: "1",
                    subtitle: "Upcoming Event",
                    icon: Icons.calendar_month_outlined,
                    iconColor:
                        const Color(0xFF7C5CFC),
                    backgroundColor:
                        const Color(0xFFF1EDFF),
                    onTap: () {
                      _showMessage(
                        context,
                        "Events section",
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // =================================================
              // QUICK ACTIONS TITLE
              // =================================================

              const Text(
                "Quick Actions",
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF263238),
                ),
              ),

              const SizedBox(height: 14),

              // =================================================
              // QUICK ACTIONS
              // =================================================

              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.25,
                shrinkWrap: true,
                physics:
                    const NeverScrollableScrollPhysics(),
                children: [

                  _ActionCard(
                    title: "Pay Maintenance",
                    icon: Icons.currency_rupee,
                    color:
                        const Color(0xFF16A085),
                    onTap: () {
                      _showMessage(
                        context,
                        "Pay Maintenance",
                      );
                    },
                  ),

                  _ActionCard(
                    title: "Raise Complaint",
                    icon: Icons.chat_bubble_outline,
                    color:
                        const Color(0xFFE74C3C),
                    onTap: () {
                      _showMessage(
                        context,
                        "Raise Complaint",
                      );
                    },
                  ),

                  _ActionCard(
                    title: "Notices",
                    icon: Icons.notifications_none,
                    color:
                        const Color(0xFFFF9800),
                    onTap: () {
                      _showMessage(
                        context,
                        "Notices",
                      );
                    },
                  ),

                  _ActionCard(
                    title: "My Payments",
                    icon: Icons.credit_card_outlined,
                    color:
                        const Color(0xFF3F8CFF),
                    onTap: () {
                      _showMessage(
                        context,
                        "My Payments",
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // =============================================================
  // RESIDENT HEADER
  // =============================================================

  Widget _buildResidentHeader(
    BuildContext context,
    UserModel user,
    String flatDisplay,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.05,
            ),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [

          // =====================================================
          // PROFILE IMAGE
          // =====================================================

          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFE8F1FF),
              border: Border.all(
                color: const Color(0xFF3F8CFF),
                width: 2,
              ),
            ),
            child: const Icon(
              Icons.person,
              size: 42,
              color: Color(0xFF3F8CFF),
            ),
          ),

          const SizedBox(width: 16),

          // =====================================================
          // USER DETAILS
          // =====================================================

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [

                const Text(
                  "Welcome,",
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.grey,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  user.name,
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF263238),
                  ),
                ),

                const SizedBox(height: 5),

                Row(
                  children: [
                    const Icon(
                      Icons.home_outlined,
                      size: 17,
                      color: Color(0xFF607D8B),
                    ),

                    const SizedBox(width: 5),

                    Expanded(
                      child: Text(
                        "Flat No. $flatDisplay",
                        maxLines: 1,
                        overflow:
                            TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF607D8B),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // DRAWER
  // =============================================================

  Widget _buildDrawer(
    BuildContext context,
    String societyName,
  ) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [

            // ===================================================
            // DRAWER HEADER
            // ===================================================

            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                20,
                25,
                20,
                25,
              ),
              decoration: const BoxDecoration(
                color: Color(0xFF1565C0),
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [

                  const CircleAvatar(
                    radius: 32,
                    backgroundColor:
                        Colors.white,
                    child: Icon(
                      Icons.person,
                      size: 38,
                      color:
                          Color(0xFF1565C0),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    user.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    societyName,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

            // ===================================================
            // DRAWER OPTIONS
            // ===================================================

            _drawerTile(
              context,
              icon: Icons.dashboard_outlined,
              title: "Dashboard",
              onTap: () {
                Navigator.pop(context);
              },
            ),

            _drawerTile(
              context,
              icon: Icons.currency_rupee,
              title: "Maintenance",
              onTap: () {
                Navigator.pop(context);
                _showMessage(
                  context,
                  "Maintenance",
                );
              },
            ),

            _drawerTile(
              context,
              icon: Icons.report_problem_outlined,
              title: "Complaints",
              onTap: () {
                Navigator.pop(context);
                _showMessage(
                  context,
                  "Complaints",
                );
              },
            ),

            _drawerTile(
              context,
              icon: Icons.campaign_outlined,
              title: "Notices",
              onTap: () {
                Navigator.pop(context);
                _showMessage(
                  context,
                  "Notices",
                );
              },
            ),

            _drawerTile(
              context,
              icon: Icons.credit_card_outlined,
              title: "My Payments",
              onTap: () {
                Navigator.pop(context);
                _showMessage(
                  context,
                  "My Payments",
                );
              },
            ),

            _drawerTile(
              context,
              icon: Icons.calendar_month_outlined,
              title: "Events",
              onTap: () {
                Navigator.pop(context);
                _showMessage(
                  context,
                  "Events",
                );
              },
            ),

            _drawerTile(
              context,
              icon: Icons.person_outline,
              title: "My Profile",
              onTap: () {
                Navigator.pop(context);
                _showMessage(
                  context,
                  "My Profile",
                );
              },
            ),

            const Spacer(),

            const Divider(),

            _drawerTile(
              context,
              icon: Icons.logout,
              title: "Logout",
              onTap: () {
                Navigator.pop(context);

                Navigator.of(context)
                    .popUntil(
                  (route) => route.isFirst,
                );
              },
            ),

            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  // =============================================================
  // DRAWER TILE
  // =============================================================

  Widget _drawerTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: const Color(0xFF455A64),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }

  // =============================================================
  // MESSAGE
  // =============================================================

  static void _showMessage(
    BuildContext context,
    String message,
  ) {
    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(
          "$message will be available soon.",
        ),
        behavior:
            SnackBarBehavior.floating,
      ),
    );
  }
}

// =================================================================
// OVERVIEW CARD
// =================================================================

class _OverviewCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final VoidCallback onTap;

  const _OverviewCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius:
          BorderRadius.circular(15),
      child: InkWell(
        borderRadius:
            BorderRadius.circular(15),
        onTap: onTap,
        child: Padding(
          padding:
              const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [

              // Icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white
                      .withValues(alpha: 0.75),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 22,
                ),
              ),

              const Spacer(),

              // Value
              Text(
                value,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight:
                      FontWeight.bold,
                  color: iconColor,
                ),
              ),

              const SizedBox(height: 3),

              // Title
              Text(
                title,
                maxLines: 1,
                overflow:
                    TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight:
                      FontWeight.w600,
                  color: Color(0xFF263238),
                ),
              ),

              const SizedBox(height: 2),

              // Subtitle
              Text(
                subtitle,
                maxLines: 1,
                overflow:
                    TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: Color(0xFF607D8B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =================================================================
// QUICK ACTION CARD
// =================================================================

class _ActionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius:
          BorderRadius.circular(15),
      child: InkWell(
        borderRadius:
            BorderRadius.circular(15),
        onTap: onTap,
        child: Container(
          padding:
              const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(15),
            border: Border.all(
              color: const Color(
                0xFFE2E6EA,
              ),
            ),
          ),
          child: Column(
            mainAxisAlignment:
                MainAxisAlignment.center,
            children: [

              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(
                    alpha: 0.12,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 25,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                title,
                textAlign:
                    TextAlign.center,
                maxLines: 2,
                overflow:
                    TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight:
                      FontWeight.w600,
                  color: Color(0xFF263238),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}