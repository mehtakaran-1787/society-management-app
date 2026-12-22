import 'package:flutter/material.dart';

import '../../app/widgets/user_avatar.dart';
import '../../app/routes/app_routes.dart';
import '../../models/user_model.dart';
import '../../services/admin_data_service.dart';
import '../../services/auth_service.dart';
import '../admin/admin_management_screen.dart';
import '../profile/profile_screen.dart';
import '../complaints/complaint_form_screen.dart';
import 'resident_notices_screen.dart';
import 'resident_events_screen.dart';
import 'resident_payments_screen.dart';
import 'resident_receipts_screen.dart';
import 'resident_maintenance_payment_screen.dart';
import '../security/security_emergency_contacts_screen.dart';
import 'resident_notifications_screen.dart';

class ResidentDashboard extends StatefulWidget {
  final UserModel user;

  const ResidentDashboard({super.key, required this.user});

  @override
  State<ResidentDashboard> createState() => _ResidentDashboardState();
}

class _ResidentDashboardState extends State<ResidentDashboard> {
  final AdminDataService _adminDataService = AdminDataService();
  Map<String, dynamic>? _maintenanceRecord;
  bool _isLoadingMaintenance = true;
  int _activeComplaintCount = 0;
  bool _isLoadingComplaints = true;
  int _noticeCount = 0;
  bool _isLoadingNotices = true;
  int _eventCount = 0;
  bool _isLoadingEvents = true;

  UserModel get user => widget.user;

  @override
  void initState() {
    super.initState();
    _loadMaintenanceRecord();
    _loadActiveComplaintCount();
    _loadNoticeCount();
    _loadEventCount();
  }

  Future<void> _loadEventCount() async {
    final societyName = user.societyName?.trim().isNotEmpty == true
        ? user.societyName!.trim()
        : 'Green Valley Society';

    try {
      final events = await _adminDataService.getRecords(
        AdminSection.events,
        societyName,
      );
      if (!mounted) return;
      setState(() {
        _eventCount = events.length;
        _isLoadingEvents = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingEvents = false);
    }
  }

  Future<void> _loadNoticeCount() async {
    final societyName = user.societyName?.trim().isNotEmpty == true
        ? user.societyName!.trim()
        : 'Green Valley Society';

    try {
      final notices = await _adminDataService.getRecords(
        AdminSection.notices,
        societyName,
      );
      if (!mounted) return;
      setState(() {
        _noticeCount = notices.length;
        _isLoadingNotices = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingNotices = false);
    }
  }

  Future<void> _loadActiveComplaintCount() async {
    final societyName = user.societyName?.trim().isNotEmpty == true
        ? user.societyName!.trim()
        : 'Green Valley Society';

    try {
      final complaints = await _adminDataService.getRecords(
        AdminSection.complaints,
        societyName,
      );
      if (!mounted) return;
      setState(() {
        _activeComplaintCount = complaints
            .where(
              (complaint) =>
                  complaint['status'] != 'Completed' &&
                  complaint['status'] != 'Resolved',
            )
            .length;
        _isLoadingComplaints = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingComplaints = false);
    }
  }

  Future<void> _loadMaintenanceRecord() async {
    final societyName = user.societyName?.trim().isNotEmpty == true
        ? user.societyName!.trim()
        : 'Green Valley Society';
    final flatNo = user.flatNo?.trim().toLowerCase() ?? '';
    final residentName = user.name.trim().toLowerCase();
    final now = DateTime.now();
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final month = '${months[now.month - 1]} ${now.year}';

    try {
      final records = await _adminDataService.getRecords(
        AdminSection.maintenance,
        societyName,
      );
      final record = records.cast<Map<String, dynamic>?>().firstWhere(
        (record) =>
            '${record?['month'] ?? ''}' == month &&
            '${record?['residentName'] ?? ''}'.trim().toLowerCase() ==
                residentName &&
            '${record?['flatNo'] ?? ''}'.trim().toLowerCase() == flatNo,
        orElse: () => null,
      );
      if (!mounted) return;
      setState(() {
        _maintenanceRecord = record;
        _isLoadingMaintenance = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _maintenanceRecord = null;
        _isLoadingMaintenance = false;
      });
    }
  }

  Future<void> _openProfile() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ProfileScreen(user: user)),
    );
    if (mounted) {
      setState(() {});
      _loadMaintenanceRecord();
    }
  }

  Future<void> _openComplaintForm() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => ComplaintFormScreen(user: user)),
    );
    if (mounted) _loadActiveComplaintCount();
  }

  Future<void> _openComplaints() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminManagementScreen(
          admin: user,
          section: AdminSection.complaints,
        ),
      ),
    );
    if (mounted) _loadActiveComplaintCount();
  }

  Future<void> _openNotices() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => ResidentNoticesScreen(user: user)),
    );
    if (mounted) _loadNoticeCount();
  }

  Future<void> _openEvents() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => ResidentEventsScreen(user: user)),
    );
    if (mounted) _loadEventCount();
  }

  Future<void> _openPayments() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => ResidentPaymentsScreen(user: user)),
    );
  }

  Future<void> _openMaintenancePayment() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ResidentMaintenancePaymentScreen(user: user),
      ),
    );
    if (mounted) _loadMaintenanceRecord();
  }

  Future<void> _openReceipts() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => ResidentReceiptsScreen(user: user)),
    );
  }

  Future<void> _openEmergencyContacts() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => SecurityEmergencyContactsScreen(user: user),
      ),
    );
  }

  Future<void> _openNotifications() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ResidentNotificationsScreen(user: user),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String societyName = user.societyName?.isNotEmpty == true
        ? user.societyName!
        : "Green Valley Society";

    final String flatNumber = user.flatNo?.isNotEmpty == true
        ? user.flatNo!
        : "Not Assigned";

    final String wing = user.wing?.isNotEmpty == true ? user.wing! : "";

    final isMaintenancePaid =
        '${_maintenanceRecord?['status'] ?? ''}'.toLowerCase() == 'paid';
    final maintenanceAmount = isMaintenancePaid
        ? 0
        : (_maintenanceRecord?['amount'] as num?)?.toDouble() ?? 2500;

    final String flatDisplay = wing.isNotEmpty
        ? "$flatNumber, $wing"
        : flatNumber;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),

      // =========================================================
      // DRAWER
      // =========================================================
      drawer: _buildDrawer(context, societyName),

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
              icon: const Icon(Icons.menu, color: Color(0xFF263238)),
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
            tooltip: 'Open notifications',
            icon: const Icon(
              Icons.notifications_none,
              color: Color(0xFF263238),
            ),
            onPressed: _openNotifications,
          ),
          IconButton(
            tooltip: 'Edit profile',
            onPressed: _openProfile,
            icon: UserAvatar(
              user: user,
              radius: 16,
              backgroundColor: const Color(0xFFE8F1FF),
              foregroundColor: const Color(0xFF263238),
            ),
          ),
        ],
      ),

      // =========================================================
      // BODY
      // =========================================================
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // =================================================
              // RESIDENT HEADER
              // =================================================
              _buildResidentHeader(context, user, flatDisplay),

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
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _OverviewCard(
                    title: "Maintenance Due",
                    value: _isLoadingMaintenance
                        ? '...'
                        : '₹${maintenanceAmount.toStringAsFixed(0)}',
                    subtitle: _isLoadingMaintenance
                        ? 'Checking status'
                        : isMaintenancePaid
                        ? 'Paid'
                        : 'Current Month',
                    icon: Icons.currency_rupee,
                    iconColor: const Color(0xFF16A085),
                    backgroundColor: const Color(0xFFE8F8F3),
                    onTap: _openMaintenancePayment,
                  ),

                  _OverviewCard(
                    title: "Active Complaints",
                    value: _isLoadingComplaints
                        ? '...'
                        : '$_activeComplaintCount',
                    subtitle: "Open Complaints",
                    icon: Icons.report_problem_outlined,
                    iconColor: const Color(0xFF3F8CFF),
                    backgroundColor: const Color(0xFFEAF3FF),
                    onTap: () {
                      _openComplaints();
                    },
                  ),

                  _OverviewCard(
                    title: "New Notices",
                    value: _isLoadingNotices ? '...' : '$_noticeCount',
                    subtitle: "Published Notices",
                    icon: Icons.notifications_active_outlined,
                    iconColor: const Color(0xFFFF9800),
                    backgroundColor: const Color(0xFFFFF5E6),
                    onTap: _openNotices,
                  ),

                  _OverviewCard(
                    title: "Upcoming Events",
                    value: _isLoadingEvents ? '...' : '$_eventCount',
                    subtitle: "Society Events",
                    icon: Icons.calendar_month_outlined,
                    iconColor: const Color(0xFF7C5CFC),
                    backgroundColor: const Color(0xFFF1EDFF),
                    onTap: _openEvents,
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
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _ActionCard(
                    title: "Pay Maintenance",
                    icon: Icons.currency_rupee,
                    color: const Color(0xFF16A085),
                    onTap: _openMaintenancePayment,
                  ),

                  _ActionCard(
                    title: "Raise Complaint",
                    icon: Icons.chat_bubble_outline,
                    color: const Color(0xFFE74C3C),
                    onTap: () {
                      _openComplaintForm();
                    },
                  ),

                  _ActionCard(
                    title: "My Receipts",
                    icon: Icons.receipt_long_outlined,
                    color: const Color(0xFFFF9800),
                    onTap: _openReceipts,
                  ),

                  _ActionCard(
                    title: "My Payments",
                    icon: Icons.credit_card_outlined,
                    color: const Color(0xFF3F8CFF),
                    onTap: _openPayments,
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
        color: const Color(0xFF3F8CFF),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3F8CFF).withValues(alpha: 0.18),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: 0,
            top: 2,
            bottom: 2,
            child: IgnorePointer(
              child: Icon(
                Icons.home_work_outlined,
                size: 82,
                color: Colors.white.withValues(alpha: 0.14),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: UserAvatar(
                  user: user,
                  radius: 33,
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF3F8CFF),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Welcome,',
                      style: TextStyle(color: Colors.white, fontSize: 15),
                    ),
                    const SizedBox(height: 3),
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
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.home_outlined,
                          size: 16,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            'Flat No. $flatDisplay',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.people_outline,
                          size: 16,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Total members: ${user.memberCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =============================================================
  // DRAWER
  // =============================================================

  Widget _buildDrawer(BuildContext context, String societyName) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            // ===================================================
            // DRAWER HEADER
            // ===================================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 25, 20, 25),
              decoration: const BoxDecoration(color: Color(0xFF1565C0)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UserAvatar(
                    user: user,
                    radius: 32,
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF1565C0),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    user.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    societyName,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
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
                _openMaintenancePayment();
              },
            ),

            _drawerTile(
              context,
              icon: Icons.report_problem_outlined,
              title: "Complaints",
              onTap: () {
                Navigator.pop(context);
                _openComplaints();
              },
            ),

            _drawerTile(
              context,
              icon: Icons.campaign_outlined,
              title: "Notices",
              onTap: () {
                Navigator.pop(context);
                _openNotices();
              },
            ),

            _drawerTile(
              context,
              icon: Icons.credit_card_outlined,
              title: "My Payments",
              onTap: () {
                Navigator.pop(context);
                _openPayments();
              },
            ),

            _drawerTile(
              context,
              icon: Icons.calendar_month_outlined,
              title: "Events",
              onTap: () {
                Navigator.pop(context);
                _openEvents();
              },
            ),

            _drawerTile(
              context,
              icon: Icons.person_outline,
              title: "My Profile",
              onTap: () {
                Navigator.pop(context);
                _openProfile();
              },
            ),

            _drawerTile(
              context,
              icon: Icons.call,
              title: "Emergency Call",
              onTap: () {
                Navigator.pop(context);
                _openEmergencyContacts();
              },
            ),

            const Spacer(),

            const Divider(),

            _drawerTile(
              context,
              icon: Icons.logout,
              title: "Logout",
              onTap: () async {
                await AuthService().logoutUser();
                if (!context.mounted) return;
                Navigator.of(context).pushNamedAndRemoveUntil(
                  AppRoutes.roleSelection,
                  (route) => false,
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
      leading: Icon(icon, color: const Color(0xFF455A64)),
      title: Text(
        title,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      ),
      onTap: onTap,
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
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.75),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),

              const Spacer(),

              // Value
              Text(
                value,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: iconColor,
                ),
              ),

              const SizedBox(height: 3),

              // Title
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF263238),
                ),
              ),

              const SizedBox(height: 2),

              // Subtitle
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFE2E6EA)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 25),
              ),

              const SizedBox(height: 10),

              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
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
