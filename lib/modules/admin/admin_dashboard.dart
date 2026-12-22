import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/admin_data_service.dart';

import '../../app/widgets/custom_drawer.dart';
import '../../app/widgets/dashboard_card.dart';
import '../../app/widgets/dashboard_header.dart';
import '../../app/widgets/quick_action_card.dart';
import '../../app/widgets/user_avatar.dart';
import 'admin_management_screen.dart';
import 'admin_notifications_screen.dart';
import 'admin_reports_screen.dart';
import '../profile/profile_screen.dart';

class AdminDashboard extends StatefulWidget {
  final UserModel user;

  const AdminDashboard({super.key, required this.user});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int currentIndex = 0;
  final AdminDataService _dataService = AdminDataService();
  List<Map<String, dynamic>> _residents = [];
  List<Map<String, dynamic>> _complaints = [];
  List<Map<String, dynamic>> _visitors = [];
  List<Map<String, dynamic>> _maintenanceRecords = [];
  int _unreadNotificationCount = 0;
  bool _isLoading = true;
  String? _loadError;

  String get _societyName => widget.user.societyName?.trim().isNotEmpty == true
      ? widget.user.societyName!.trim()
      : 'Society';

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final results = await Future.wait([
        _dataService.getRecords(AdminSection.residents, _societyName),
        _dataService.getRecords(AdminSection.complaints, _societyName),
        _dataService.getRecords(AdminSection.visitors, _societyName),
        _dataService.getRecords(AdminSection.maintenance, _societyName),
      ]);
      final unreadNotificationCount = await _dataService
          .getUnreadActivityNotificationCount(_societyName);
      if (!mounted) return;
      setState(() {
        _residents = results[0];
        _complaints = results[1];
        _visitors = results[2];
        _maintenanceRecords = results[3];
        _unreadNotificationCount = unreadNotificationCount;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load dashboard data: $error';
        _isLoading = false;
      });
    }
  }

  Future<void> _openSection(AdminSection section) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            AdminManagementScreen(admin: widget.user, section: section),
      ),
    );
    if (mounted) {
      await _loadSummary();
    }
  }

  Future<void> _openReports() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => AdminReportsScreen(admin: widget.user)),
    );
    if (mounted) {
      await _loadSummary();
    }
  }

  Future<void> _openNotifications() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminNotificationsScreen(admin: widget.user),
      ),
    );
    if (mounted) await _loadSummary();
  }

  Future<void> _openProfile() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ProfileScreen(user: widget.user)),
    );
    if (mounted) setState(() {});
  }

  void _onBottomNavigationTap(int index) {
    if (index == 1) {
      _openNotifications();
    } else if (index == 2) {
      _openReports();
    }
  }

  int get _openComplaintCount => _complaints
      .where(
        (item) => item['status'] != 'Completed' && item['status'] != 'Resolved',
      )
      .length;

  int get _totalResidentMembers => _residents.fold<int>(
    0,
    (total, resident) =>
        total + ((resident['memberCount'] as num?)?.toInt() ?? 1),
  );

  double _collectionForStatus(String status) => _maintenanceRecords
      .where((record) => record['status'] == status)
      .fold<double>(
        0,
        (total, record) =>
            total + ((record['amount'] as num?)?.toDouble() ?? 0),
      );

  String _formatRupees(double amount) {
    final value = amount.round().toString();
    if (value.length <= 3) return '₹$value';
    final leadingDigits = value.substring(0, value.length - 3);
    final groupedLeadingDigits = leadingDigits.replaceAllMapped(
      RegExp(r'\B(?=(\d{2})+(?!\d))'),
      (_) => ',',
    );
    return '₹$groupedLeadingDigits,${value.substring(value.length - 3)}';
  }

  String get _totalCollection => _formatRupees(_collectionForStatus('Paid'));

  String get _pendingCollection =>
      _formatRupees(_collectionForStatus('Pending'));

  int get _visitorsToday {
    final now = DateTime.now();
    return _visitors
        .where((item) {
          final time = DateTime.tryParse('${item['createdAt']}');
          return time != null &&
              time.year == now.year &&
              time.month == now.month &&
              time.day == now.day;
        })
        .fold(
          0,
          (total, item) =>
              total + (int.tryParse('${item['memberCount'] ?? 1}') ?? 1),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),

      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1565C0),
        title: const Text(
          "Admin Dashboard",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Open notifications',
            onPressed: _openNotifications,
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications, color: Colors.white),
                if (_unreadNotificationCount > 0)
                  Positioned(
                    right: -7,
                    top: -5,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 17),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$_unreadNotificationCount',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit profile',
            onPressed: _openProfile,
            icon: UserAvatar(
              user: widget.user,
              radius: 16,
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF1565C0),
            ),
          ),
        ],
      ),

      drawer: CustomDrawer(
        user: widget.user,
        onNotificationsRead: () {
          _loadSummary();
        },
      ),

      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_loadError!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _loadSummary,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadSummary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DashboardHeader(
                      societyName: _societyName,
                      user: widget.user,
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
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 15,
                      crossAxisSpacing: 15,
                      childAspectRatio: 0.65,
                      children: [
                        DashboardCard(
                          title: "Total Residents",
                          value: '$_totalResidentMembers',
                          icon: Icons.people,
                          color: Colors.blue,
                        ),

                        const DashboardCard(
                          title: "Total Flats",
                          value: "80",
                          icon: Icons.apartment,
                          color: Colors.indigo,
                        ),

                        DashboardCard(
                          title: "Total Collection",
                          value: _totalCollection,
                          icon: Icons.currency_rupee,
                          color: Colors.orange,
                        ),

                        DashboardCard(
                          title: "Pending Collection",
                          value: _pendingCollection,
                          icon: Icons.pending_actions,
                          color: Colors.deepOrange,
                        ),

                        DashboardCard(
                          title: "Active Complaints",
                          value: '$_openComplaintCount',
                          icon: Icons.report_problem,
                          color: Colors.red,
                        ),

                        DashboardCard(
                          title: "Today's Visitors",
                          value: '$_visitorsToday',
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
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 15,
                      crossAxisSpacing: 15,
                      childAspectRatio: 0.8,
                      children: [
                        QuickActionCard(
                          title: "Residents",
                          icon: Icons.people,
                          color: Colors.blue,
                          onTap: () => _openSection(AdminSection.residents),
                        ),

                        QuickActionCard(
                          title: "Complaints",
                          icon: Icons.report_problem,
                          color: Colors.red,
                          onTap: () => _openSection(AdminSection.complaints),
                        ),

                        QuickActionCard(
                          title: "Maintenance",
                          icon: Icons.currency_rupee,
                          color: Colors.green,
                          onTap: () => _openSection(AdminSection.maintenance),
                        ),

                        QuickActionCard(
                          title: "Notices",
                          icon: Icons.campaign,
                          color: Colors.orange,
                          onTap: () => _openSection(AdminSection.notices),
                        ),

                        QuickActionCard(
                          title: "Events",
                          icon: Icons.calendar_month_outlined,
                          color: Colors.blueGrey,
                          onTap: () => _openSection(AdminSection.events),
                        ),

                        QuickActionCard(
                          title: "Visitors",
                          icon: Icons.person_pin,
                          color: Colors.purple,
                          onTap: () => _openSection(AdminSection.visitors),
                        ),
                      ],
                    ),

                    const SizedBox(height: 25),
                  ],
                ),
              ),
            ),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,

        onTap: _onBottomNavigationTap,

        selectedItemColor: const Color(0xFF1565C0),

        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications),
                if (_unreadNotificationCount > 0)
                  Positioned(
                    right: -8,
                    top: -5,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 16),
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$_unreadNotificationCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            label: "Notifications",
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: "Reports",
          ),
        ],
      ),
    );
  }
}
