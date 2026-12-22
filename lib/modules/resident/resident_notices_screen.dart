import 'package:flutter/material.dart';

import '../../database/database_helper.dart';
import '../../models/user_model.dart';
import '../../services/admin_data_service.dart';

class ResidentNoticesScreen extends StatefulWidget {
  final UserModel user;

  const ResidentNoticesScreen({super.key, required this.user});

  @override
  State<ResidentNoticesScreen> createState() => _ResidentNoticesScreenState();
}

class _ResidentNoticesScreenState extends State<ResidentNoticesScreen> {
  final AdminDataService _dataService = AdminDataService();
  List<Map<String, dynamic>> _notices = [];
  String? _adminName;
  bool _isLoading = true;
  String? _loadError;

  String get _societyName => widget.user.societyName?.trim().isNotEmpty == true
      ? widget.user.societyName!.trim()
      : 'Green Valley Society';

  @override
  void initState() {
    super.initState();
    _loadNotices();
  }

  Future<void> _loadNotices() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final notices = await _dataService.getRecords(
        AdminSection.notices,
        _societyName,
      );
      final admins = await DatabaseHelper.instance.getUsersByRoleAndSociety(
        'Admin',
        _societyName,
      );
      if (!mounted) return;
      setState(() {
        _notices = notices;
        final name = admins.isEmpty ? '' : '${admins.first['name'] ?? ''}';
        _adminName = name.trim().isEmpty ? null : name.trim();
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load notices: $error';
        _isLoading = false;
      });
    }
  }

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse('$value');
    if (date == null) return '';
    return '${date.day}/${date.month}/${date.year}';
  }

  Widget _buildNoticeCard(Map<String, dynamic> notice) {
    final title = '${notice['title'] ?? ''}'.trim();
    final details = '${notice['details'] ?? ''}'.trim();
    final date = _formatDate(notice['createdAt']);
    final adminName = _adminName ?? 'Society Secretary';

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.campaign_outlined, color: Color(0xFFFF9800)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (date.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Posted $date',
                style: TextStyle(color: Colors.blueGrey.shade600),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Posted by $adminName (Society Secretary)',
              style: TextStyle(color: Colors.blueGrey.shade600),
            ),
            if (details.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(details),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Notices'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh notices',
            onPressed: _isLoading ? null : _loadNotices,
            icon: const Icon(Icons.refresh),
          ),
        ],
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
                      onPressed: _loadNotices,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadNotices,
              child: _notices.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 120),
                        Icon(
                          Icons.campaign_outlined,
                          size: 48,
                          color: Colors.blueGrey.shade300,
                        ),
                        const SizedBox(height: 12),
                        const Center(child: Text('No notices posted yet.')),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _notices.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) =>
                          _buildNoticeCard(_notices[index]),
                    ),
            ),
    );
  }
}
