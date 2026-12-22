import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/admin_data_service.dart';

class ResidentPaymentsScreen extends StatefulWidget {
  final UserModel user;

  const ResidentPaymentsScreen({super.key, required this.user});

  @override
  State<ResidentPaymentsScreen> createState() => _ResidentPaymentsScreenState();
}

class _ResidentPaymentsScreenState extends State<ResidentPaymentsScreen> {
  final AdminDataService _dataService = AdminDataService();
  List<_PaymentEntry> _payments = [];
  bool _isLoading = true;
  String? _loadError;

  String get _societyName => widget.user.societyName?.trim().isNotEmpty == true
      ? widget.user.societyName!.trim()
      : 'Green Valley Society';

  @override
  void initState() {
    super.initState();
    _loadPayments();
  }

  Future<void> _loadPayments() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final records = await _dataService.getRecords(
        AdminSection.maintenance,
        _societyName,
      );
      final now = DateTime.now();
      final residentName = widget.user.name.trim().toLowerCase();
      final flatNo = widget.user.flatNo?.trim().toLowerCase() ?? '';
      final recordsByMonth = <DateTime, Map<String, dynamic>>{};

      for (final record in records) {
        if ('${record['residentName'] ?? ''}'.trim().toLowerCase() !=
                residentName ||
            '${record['flatNo'] ?? ''}'.trim().toLowerCase() != flatNo ||
            '${record['status'] ?? ''}'.trim().toLowerCase() != 'paid') {
          continue;
        }

        final month = _parseMonth(record['month'], now.year);
        if (month == null ||
            month.year != now.year ||
            month.month > now.month) {
          continue;
        }
        recordsByMonth.putIfAbsent(
          DateTime(month.year, month.month),
          () => record,
        );
      }

      final orderedPayments = recordsByMonth.entries.toList()
        ..sort((first, second) => first.key.compareTo(second.key));
      if (!mounted) return;
      setState(() {
        _payments = [
          for (final entry in orderedPayments)
            _PaymentEntry(
              month: entry.key,
              amount: (entry.value['amount'] as num?)?.toDouble() ?? 0,
            ),
        ];
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load payment history: $error';
        _isLoading = false;
      });
    }
  }

  DateTime? _parseMonth(dynamic value, int defaultYear) {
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
    final monthText = '$value'.trim().toLowerCase().replaceAll(',', ' ');
    final parts = monthText.split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return null;

    final monthIndex = months.indexWhere(
      (month) =>
          month.toLowerCase() == parts.first ||
          month.substring(0, 3).toLowerCase() == parts.first,
    );
    if (monthIndex < 0) return null;

    final year = parts.length > 1
        ? int.tryParse(parts[1]) ?? defaultYear
        : defaultYear;
    return DateTime(year, monthIndex + 1);
  }

  String _formatMonth(DateTime date) {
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
    return '${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('My Payments'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh payment history',
            onPressed: _isLoading ? null : _loadPayments,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Text(
              "Current Year's Payment History",
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: _isLoading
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
                            onPressed: _loadPayments,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _payments.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No paid maintenance history from January to this month.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.blueGrey.shade600),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadPayments,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _payments.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final payment = _payments[index];
                        return Card(
                          margin: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFE8F8F3),
                              child: Icon(
                                Icons.check,
                                color: Color(0xFF16A085),
                              ),
                            ),
                            title: Text(
                              _formatMonth(payment.month),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: const Text('Paid'),
                            trailing: Text(
                              '₹${payment.amount.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PaymentEntry {
  final DateTime month;
  final double amount;

  const _PaymentEntry({required this.month, required this.amount});
}
