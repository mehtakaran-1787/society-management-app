import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/admin_data_service.dart';

class AdminReportsScreen extends StatefulWidget {
  final UserModel admin;

  const AdminReportsScreen({super.key, required this.admin});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  final AdminDataService _service = AdminDataService();
  bool _isLoading = true;
  String? _error;
  Map<AdminSection, List<Map<String, dynamic>>> _records = {};

  String get _societyName => widget.admin.societyName?.trim().isNotEmpty == true
      ? widget.admin.societyName!.trim()
      : 'Society';

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final entries = await Future.wait(
        AdminSection.values.map(
          (section) => _service.getRecords(section, _societyName),
        ),
      );
      if (!mounted) return;
      setState(() {
        _records = {
          for (var index = 0; index < AdminSection.values.length; index++)
            AdminSection.values[index]: entries[index],
        };
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not generate report: $error';
        _isLoading = false;
      });
    }
  }

  String _formatReportMonth(DateTime date) {
    const monthNames = [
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
    return '${monthNames[date.month - 1]} ${date.year}';
  }

  List<Map<String, dynamic>> _recordsForCurrentMonth(AdminSection section) {
    final now = DateTime.now();
    final records = _records[section] ?? [];
    if (section == AdminSection.maintenance) {
      final currentMonth = _formatReportMonth(now);
      return records
          .where((record) => '${record['month'] ?? ''}' == currentMonth)
          .toList();
    }
    if (section == AdminSection.complaints) {
      return records.where((record) {
        final createdAt = DateTime.tryParse(
          '${record['createdAt'] ?? ''}',
        )?.toLocal();
        return createdAt != null &&
            createdAt.year == now.year &&
            createdAt.month == now.month;
      }).toList();
    }
    return records;
  }

  double get _paidAmount {
    return _recordsForCurrentMonth(AdminSection.maintenance)
        .where((record) => record['status'] == 'Paid')
        .fold<double>(
          0,
          (total, record) => total + (record['amount'] as num).toDouble(),
        );
  }

  double get _pendingAmount {
    return _recordsForCurrentMonth(AdminSection.maintenance)
        .where((record) => record['status'] != 'Paid')
        .fold<double>(
          0,
          (total, record) => total + (record['amount'] as num).toDouble(),
        );
  }

  int _countWhere(AdminSection section, String key, String value) =>
      _recordsForCurrentMonth(
        section,
      ).where((record) => record[key] == value).length;

  @override
  Widget build(BuildContext context) {
    final currentMonth = _formatReportMonth(DateTime.now());
    final residents = _records[AdminSection.residents]?.length ?? 0;
    final openComplaints = _recordsForCurrentMonth(AdminSection.complaints)
        .where(
          (record) =>
              record['status'] != 'Completed' && record['status'] != 'Resolved',
        )
        .length;
    final visitorsToday = (_records[AdminSection.visitors] ?? []).where((
      record,
    ) {
      final date = DateTime.tryParse('${record['createdAt']}');
      final now = DateTime.now();
      return date != null &&
          date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    }).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Society Reports'),
        actions: [
          IconButton(
            tooltip: 'Refresh report',
            onPressed: _isLoading ? null : _loadReport,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _loadReport,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadReport,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    widget.admin.societyName?.trim().isNotEmpty == true
                        ? widget.admin.societyName!
                        : 'Society',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$currentMonth report',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  _ReportCard(
                    title: 'Residents',
                    value: '$residents',
                    icon: Icons.people_outline,
                    color: Colors.blue,
                  ),
                  _ReportCard(
                    title: 'Open complaints',
                    value: '$openComplaints',
                    icon: Icons.report_problem_outlined,
                    color: Colors.deepOrange,
                  ),
                  _ReportCard(
                    title: 'Maintenance collected',
                    value: '₹${_paidAmount.toStringAsFixed(2)}',
                    icon: Icons.currency_rupee,
                    color: Colors.green,
                  ),
                  _ReportCard(
                    title: 'Maintenance outstanding',
                    value: '₹${_pendingAmount.toStringAsFixed(2)}',
                    icon: Icons.pending_actions,
                    color: Colors.orange,
                  ),
                  _ReportCard(
                    title: 'Notices published',
                    value: '${_records[AdminSection.notices]?.length ?? 0}',
                    icon: Icons.campaign_outlined,
                    color: Colors.purple,
                  ),
                  _ReportCard(
                    title: 'Visitors recorded today',
                    value: '$visitorsToday',
                    icon: Icons.directions_walk,
                    color: Colors.teal,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Complaint status · current month',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  _StatusLine(
                    label: 'Open',
                    count: _countWhere(
                      AdminSection.complaints,
                      'status',
                      'Open',
                    ),
                  ),
                  _StatusLine(
                    label: 'In Progress',
                    count: _countWhere(
                      AdminSection.complaints,
                      'status',
                      'In Progress',
                    ),
                  ),
                  _StatusLine(
                    label: 'Completed',
                    count: _recordsForCurrentMonth(AdminSection.complaints)
                        .where(
                          (record) =>
                              record['status'] == 'Completed' ||
                              record['status'] == 'Resolved',
                        )
                        .length,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Maintenance status · current month',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  _StatusLine(
                    label: 'Paid',
                    count: _countWhere(
                      AdminSection.maintenance,
                      'status',
                      'Paid',
                    ),
                  ),
                  _StatusLine(
                    label: 'Pending',
                    count: _countWhere(
                      AdminSection.maintenance,
                      'status',
                      'Pending',
                    ),
                  ),
                  _StatusLine(
                    label: 'Overdue',
                    count: _countWhere(
                      AdminSection.maintenance,
                      'status',
                      'Overdue',
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _ReportCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: .12),
          child: Icon(icon, color: color),
        ),
        title: Text(title),
        trailing: Text(
          value,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  final String label;
  final int count;

  const _StatusLine({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      title: Text(label),
      trailing: Text(
        '$count',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }
}
