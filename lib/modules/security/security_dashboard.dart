import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/widgets/user_avatar.dart';
import '../../app/routes/app_routes.dart';
import '../../models/user_model.dart';
import '../../services/admin_data_service.dart';
import '../../services/auth_service.dart';
import '../admin/admin_management_screen.dart';
import '../profile/profile_screen.dart';
import 'security_emergency_contacts_screen.dart';

class SecurityDashboard extends StatefulWidget {
  final UserModel user;

  const SecurityDashboard({super.key, required this.user});

  @override
  State<SecurityDashboard> createState() => _SecurityDashboardState();
}

class _SecurityDashboardState extends State<SecurityDashboard> {
  final AdminDataService _dataService = AdminDataService();
  List<Map<String, dynamic>> _visitors = [];
  List<Map<String, dynamic>> _residents = [];
  final Set<String> _readVisitorNotificationIds = <String>{};
  bool _isLoading = true;
  String? _loadError;

  UserModel get user => widget.user;
  String get _societyName => user.societyName?.trim().isNotEmpty == true
      ? user.societyName!.trim()
      : 'Society';

  int get _unreadVisitorNotificationCount => _visitors.where((visitor) {
    if (visitor['status'] != 'Checked In') return false;
    final id = visitor['id'];
    return id == null || !_readVisitorNotificationIds.contains('$id');
  }).length;

  int get _visitorsToday => _visitors
      .where((visitor) => _isToday(visitor['createdAt']))
      .fold(
        0,
        (total, visitor) =>
            total + (int.tryParse('${visitor['memberCount'] ?? 1}') ?? 1),
      );

  int get _entriesToday => _visitors
      .where(
        (visitor) =>
            _isToday(visitor['createdAt']) && visitor['status'] == 'Checked In',
      )
      .length;

  int get _exitsToday => _visitors.where((visitor) {
    if (visitor['status'] != 'Checked Out') return false;
    return _isToday(visitor['checkedOutAt'] ?? visitor['createdAt']);
  }).length;

  bool _isToday(dynamic value) {
    final date = DateTime.tryParse('${value ?? ''}');
    final now = DateTime.now();
    return date != null &&
        date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  String _visitorMemberLabel(dynamic value) {
    final count = int.tryParse('$value') ?? 1;
    return '$count ${count == 1 ? 'member' : 'members'}';
  }

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }
    try {
      final results = await Future.wait([
        _dataService.getRecords(AdminSection.visitors, _societyName),
        _dataService.getRecords(AdminSection.residents, _societyName),
      ]);
      if (!mounted) return;
      setState(() {
        _visitors = results[0];
        _residents = results[1];
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load security data: $error';
        _isLoading = false;
      });
    }
  }

  Future<void> _openProfile() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ProfileScreen(user: user)),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openVisitorEntry() async {
    final visitor = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _VisitorEntryDialog(),
    );

    if (visitor == null || !mounted) return;

    try {
      await _dataService.saveRecord(AdminSection.visitors, _societyName, {
        ...visitor,
        'status': 'Checked In',
        'checkedOutAt': null,
      });
      await _recordVisitorActivity(
        'Visitor entry',
        '${visitor['visitorName']} · Flat ${visitor['flatNo']} · '
            '${visitor['memberCount']} member(s) · '
            'Purpose: ${visitor['purpose']}',
      );
      await _loadDashboardData();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not check in visitor: $error')),
      );
    }
  }

  Future<void> _openVisitorExit() async {
    final activeVisitors = _visitors
        .where((visitor) => visitor['status'] == 'Checked In')
        .toList();
    if (activeVisitors.isEmpty) {
      _showMessage('No visitors are currently checked in.');
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Visitor Exit'),
        content: SizedBox(
          width: 420,
          height: 360,
          child: ListView.separated(
            itemCount: activeVisitors.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final visitor = activeVisitors[index];
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(child: Icon(Icons.directions_walk)),
                title: Text('${visitor['visitorName'] ?? 'Visitor'}'),
                subtitle: Text(
                  'Flat ${visitor['flatNo'] ?? ''} · '
                  '${visitor['purpose'] ?? ''} · '
                  '${_visitorMemberLabel(visitor['memberCount'] ?? 1)}',
                ),
                trailing: const Icon(Icons.logout, color: Color(0xFF00965E)),
                onTap: () async {
                  Navigator.pop(dialogContext);
                  await _updateVisitorStatus(visitor, 'Checked Out');
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _openVisitorsPage() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            AdminManagementScreen(admin: user, section: AdminSection.visitors),
      ),
    );
    if (mounted) await _loadDashboardData();
  }

  Future<void> _updateVisitorStatus(
    Map<String, dynamic> visitor,
    String status,
  ) async {
    try {
      await _dataService.saveRecord(AdminSection.visitors, _societyName, {
        ...visitor,
        'status': status,
        if (status == 'Checked Out')
          'checkedOutAt': DateTime.now().toIso8601String(),
      }, id: visitor['id'] as int);
      if (status == 'Checked Out') {
        await _recordVisitorActivity(
          'Visitor checked out',
          '${visitor['visitorName']} · Flat ${visitor['flatNo']} · '
              'Purpose: ${visitor['purpose'] ?? 'Not specified'}',
        );
      }
      await _loadDashboardData();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update visitor: $error')),
      );
    }
  }

  Future<void> _recordVisitorActivity(String title, String message) async {
    try {
      await _dataService.recordActivity(
        societyName: _societyName,
        title: title,
        message: message,
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        'Activity saved, but admin notification could not be saved: $error',
      );
    }
  }

  Future<void> _showVisitorList({required bool activeOnly}) async {
    final visitors = activeOnly
        ? _visitors
              .where((visitor) => visitor['status'] == 'Checked In')
              .toList()
        : _visitors;
    if (activeOnly) {
      final unreadIds = visitors
          .map((visitor) => visitor['id'])
          .where((id) => id != null)
          .map((id) => '$id')
          .where((id) => !_readVisitorNotificationIds.contains(id))
          .toSet();
      if (unreadIds.isNotEmpty && mounted) {
        setState(() => _readVisitorNotificationIds.addAll(unreadIds));
      }
    }
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          activeOnly ? 'Visitors currently inside' : 'Visitor History',
        ),
        content: SizedBox(
          width: 420,
          height: 380,
          child: visitors.isEmpty
              ? Center(
                  child: Text(
                    activeOnly
                        ? 'No visitors are currently checked in.'
                        : 'No visitor records yet.',
                    textAlign: TextAlign.center,
                  ),
                )
              : ListView.separated(
                  itemCount: visitors.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final visitor = visitors[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${visitor['visitorName'] ?? 'Visitor'}'),
                      subtitle: Text(
                        'Flat ${visitor['flatNo'] ?? ''} · '
                        '${visitor['purpose'] ?? ''} · '
                        '${_visitorMemberLabel(visitor['memberCount'] ?? 1)}\n'
                        '${visitor['mobile'] ?? ''}',
                      ),
                      isThreeLine: true,
                      trailing: _statusBadge('${visitor['status'] ?? ''}'),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _showResidents() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Residents (${_residents.length} flat owners)'),
        content: SizedBox(
          width: 420,
          height: 380,
          child: _residents.isEmpty
              ? const Center(child: Text('No residents found.'))
              : ListView.separated(
                  itemCount: _residents.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final resident = _residents[index];
                    final wing = '${resident['wing'] ?? ''}'.trim();
                    final flatNo = '${resident['flatNo'] ?? ''}'.trim();
                    final mobile = '${resident['mobile'] ?? ''}'.trim();
                    final name = '${resident['name'] ?? 'Resident'}';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        child: Icon(Icons.person_outline),
                      ),
                      title: Text(name),
                      subtitle: Text(
                        'Flat $flatNo${wing.isEmpty ? '' : ' · Wing $wing'}\n$mobile',
                      ),
                      isThreeLine: true,
                      trailing: mobile.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Call $name',
                              icon: const Icon(Icons.call, color: Colors.green),
                              onPressed: () => _callResident(mobile, name),
                            ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _callResident(String mobile, String name) async {
    final phoneUri = Uri(scheme: 'tel', path: mobile);
    try {
      final launched = await launchUrl(
        phoneUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _showMessage('Could not open the dialer for $name ($mobile).');
      }
    } catch (error) {
      if (!mounted) return;
      _showMessage('Could not open the dialer for $name ($mobile): $error');
    }
  }

  Widget _statusBadge(String status) {
    final isInside = status == 'Checked In';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isInside ? const Color(0xFFEAF9F0) : const Color(0xFFF1F3F5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: isInside ? const Color(0xFF008A55) : Colors.blueGrey,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _callEmergencyServices() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => SecurityEmergencyContactsScreen(user: user),
      ),
    );
  }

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
              icon: const Icon(Icons.menu, color: Colors.white, size: 28),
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
          IconButton(
            tooltip: 'Refresh security dashboard',
            onPressed: _isLoading ? null : _loadDashboardData,
            icon: const Icon(Icons.refresh, color: Colors.white),
          ),
          Stack(
            children: [
              IconButton(
                tooltip: 'Visitors currently inside',
                onPressed: () => _showVisitorList(activeOnly: true),
                icon: const Icon(
                  Icons.notifications_none,
                  color: Colors.white,
                  size: 29,
                ),
              ),
              if (_unreadVisitorNotificationCount > 0)
                Positioned(
                  right: 7,
                  top: 5,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 16),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$_unreadVisitorNotificationCount',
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
          IconButton(
            tooltip: 'Edit profile',
            onPressed: _openProfile,
            icon: UserAvatar(
              user: user,
              radius: 16,
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF1565C0),
            ),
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
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              if (_loadError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_loadError!)),
                      TextButton(
                        onPressed: _loadDashboardData,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              // =================================================
              // BLUE HEADER
              // =================================================
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                decoration: const BoxDecoration(color: Color(0xFF1565C0)),
                child: Row(
                  children: [
                    // Profile
                    Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: UserAvatar(
                        user: user,
                        radius: 38,
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF1565C0),
                      ),
                    ),

                    const SizedBox(width: 18),

                    // Welcome
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Welcome,",
                            style: TextStyle(color: Colors.white, fontSize: 16),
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

                          Text(
                            user.employeeId?.trim().isNotEmpty == true
                                ? 'Guard ID ${user.employeeId!.trim()}'
                                : 'Security Guard',
                            style: const TextStyle(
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
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                      physics: const NeverScrollableScrollPhysics(),

                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,

                      childAspectRatio: 1.55,

                      children: [
                        _overviewCard(
                          icon: Icons.people,
                          iconColor: const Color(0xFF1976D2),
                          backgroundColor: const Color(0xFFEAF3FF),
                          value: '$_visitorsToday',
                          title: "Visitors Today",
                        ),

                        _overviewCard(
                          icon: Icons.login,
                          iconColor: const Color(0xFF00A65A),
                          backgroundColor: const Color(0xFFEAF9F0),
                          value: '$_entriesToday',
                          title: "Entries",
                        ),

                        _overviewCard(
                          icon: Icons.logout,
                          iconColor: const Color(0xFFF57C00),
                          backgroundColor: const Color(0xFFFFF5E5),
                          value: '$_exitsToday',
                          title: "Exits",
                        ),

                        _overviewCard(
                          icon: Icons.business,
                          iconColor: const Color(0xFF6A4BC3),
                          backgroundColor: const Color(0xFFF2EDFF),
                          value: '80',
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
              const Divider(height: 1, thickness: 1),

              // =================================================
              // QUICK ACTIONS
              // =================================================
              Container(
                width: double.infinity,
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 25),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                      physics: const NeverScrollableScrollPhysics(),

                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,

                      childAspectRatio: 1.55,

                      children: [
                        _actionCard(
                          icon: Icons.person_add,
                          iconColor: const Color(0xFF1976D2),
                          title: "Visitor Entry",
                          onTap: _openVisitorEntry,
                        ),

                        _actionCard(
                          icon: Icons.person_remove,
                          iconColor: const Color(0xFF00965E),
                          title: "Visitor Exit",
                          onTap: _openVisitorExit,
                        ),

                        _actionCard(
                          icon: Icons.people,
                          iconColor: const Color(0xFF4B35B8),
                          title: "Residents",
                          onTap: _showResidents,
                        ),

                        _actionCard(
                          icon: Icons.phone,
                          iconColor: const Color(0xFFE53935),
                          title: "Emergency Call",
                          onTap: _callEmergencyServices,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.black12, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.65),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 27, color: iconColor),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.black12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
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
                color: iconColor.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 25),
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
            decoration: const BoxDecoration(color: Color(0xFF1565C0)),

            accountName: Text(
              user.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),

            accountEmail: Text(user.email),

            currentAccountPicture: UserAvatar(
              user: user,
              radius: 32,
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF1565C0),
            ),
          ),

          ListTile(
            leading: const Icon(Icons.dashboard, color: Color(0xFF1565C0)),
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
              _openVisitorEntry();
            },
          ),

          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text("Visitor Exit"),
            onTap: () {
              Navigator.pop(context);
              _openVisitorExit();
            },
          ),

          ListTile(
            leading: const Icon(Icons.people),
            title: const Text("Residents"),
            onTap: () {
              Navigator.pop(context);
              _showResidents();
            },
          ),

          ListTile(
            leading: const Icon(Icons.directions_walk),
            title: const Text("Visitors History"),
            onTap: () {
              Navigator.pop(context);
              _openVisitorsPage();
            },
          ),

          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text("Notifications"),
            onTap: () {
              Navigator.pop(context);
              _showVisitorList(activeOnly: true);
            },
          ),

          const Divider(),

          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text("My Profile"),
            onTap: () {
              Navigator.pop(context);
              _openProfile();
            },
          ),

          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text("Logout"),
            onTap: () async {
              await AuthService().logoutUser();
              if (!context.mounted) return;
              Navigator.of(context).pushNamedAndRemoveUntil(
                AppRoutes.roleSelection,
                (route) => false,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _VisitorEntryDialog extends StatefulWidget {
  const _VisitorEntryDialog();

  @override
  State<_VisitorEntryDialog> createState() => _VisitorEntryDialogState();
}

class _VisitorEntryDialogState extends State<_VisitorEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _flatController = TextEditingController();
  final _purposeController = TextEditingController();
  final _memberCountController = TextEditingController(text: '1');

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _flatController.dispose();
    _purposeController.dispose();
    _memberCountController.dispose();
    super.dispose();
  }

  TextFormField _visitorInput(
    TextEditingController controller,
    String label, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: (value) =>
          value == null || value.trim().isEmpty ? '$label is required' : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Visitor Entry'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _visitorInput(_nameController, 'Visitor name'),
                const SizedBox(height: 12),
                _visitorInput(
                  _mobileController,
                  'Mobile number',
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                _visitorInput(_flatController, 'Flat number'),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _memberCountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: false,
                    signed: false,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Number of members',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final count = int.tryParse(value?.trim() ?? '');
                    return count == null || count < 1
                        ? 'Enter at least 1 member'
                        : null;
                  },
                ),
                const SizedBox(height: 12),
                _visitorInput(_purposeController, 'Purpose of visit'),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(context, {
              'visitorName': _nameController.text.trim(),
              'mobile': _mobileController.text.trim(),
              'flatNo': _flatController.text.trim(),
              'memberCount': int.parse(_memberCountController.text.trim()),
              'purpose': _purposeController.text.trim(),
            });
          },
          icon: const Icon(Icons.login),
          label: const Text('Check in'),
        ),
      ],
    );
  }
}
