import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/admin_data_service.dart';

class ResidentMaintenancePaymentScreen extends StatefulWidget {
  final UserModel user;

  const ResidentMaintenancePaymentScreen({super.key, required this.user});

  @override
  State<ResidentMaintenancePaymentScreen> createState() =>
      _ResidentMaintenancePaymentScreenState();
}

class _ResidentMaintenancePaymentScreenState
    extends State<ResidentMaintenancePaymentScreen> {
  final AdminDataService _dataService = AdminDataService();
  Map<String, dynamic>? _maintenanceRecord;
  Map<String, dynamic>? _nextMaintenanceRecord;
  String _paymentMethod = 'UPI';
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _loadError;

  String get _societyName => widget.user.societyName?.trim().isNotEmpty == true
      ? widget.user.societyName!.trim()
      : 'Green Valley Society';

  String get _currentMonth {
    final now = DateTime.now();
    return _formatMonth(DateTime(now.year, now.month));
  }

  String get _nextMonth {
    final now = DateTime.now();
    return _formatMonth(DateTime(now.year, now.month + 1));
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

  bool get _isPaid =>
      '${_maintenanceRecord?['status'] ?? ''}'.trim().toLowerCase() == 'paid';

  bool get _isNextMonthPaid =>
      '${_nextMaintenanceRecord?['status'] ?? ''}'.trim().toLowerCase() ==
      'paid';

  double get _amount =>
      (_maintenanceRecord?['amount'] as num?)?.toDouble() ?? 2500;

  @override
  void initState() {
    super.initState();
    _loadMaintenanceRecord();
  }

  Future<void> _loadMaintenanceRecord() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final records = await _dataService.getRecords(
        AdminSection.maintenance,
        _societyName,
      );
      final residentName = widget.user.name.trim().toLowerCase();
      final flatNo = widget.user.flatNo?.trim().toLowerCase() ?? '';
      Map<String, dynamic>? findRecord(String month) =>
          records.cast<Map<String, dynamic>?>().firstWhere(
            (item) =>
                '${item?['month'] ?? ''}' == month &&
                '${item?['residentName'] ?? ''}'.trim().toLowerCase() ==
                    residentName &&
                '${item?['flatNo'] ?? ''}'.trim().toLowerCase() == flatNo,
            orElse: () => null,
          );
      if (!mounted) return;
      setState(() {
        _maintenanceRecord = findRecord(_currentMonth);
        _nextMaintenanceRecord = findRecord(_nextMonth);
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load maintenance: $error';
        _isLoading = false;
      });
    }
  }

  Future<void> _confirmPayment({
    required String month,
    required Map<String, dynamic>? record,
  }) async {
    if (_isSubmitting ||
        '${record?['status'] ?? ''}'.trim().toLowerCase() == 'paid') {
      return;
    }
    final amount = (record?['amount'] as num?)?.toDouble() ?? _amount;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm maintenance payment'),
        content: Text(
          'Are you sure you want to pay ₹${amount.toStringAsFixed(0)} for '
          '$month using $_paymentMethod?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      final values = {
        'residentName': record?['residentName'] ?? widget.user.name,
        'flatNo': record?['flatNo'] ?? widget.user.flatNo?.trim() ?? '',
        'month': month,
        'amount': amount,
        'status': 'Paid',
        'paidAt': DateTime.now().toIso8601String(),
      };
      await _dataService.saveRecord(
        AdminSection.maintenance,
        _societyName,
        values,
        id: record?['id'] as int?,
      );
      String? notificationWarning;
      try {
        await _dataService.recordActivity(
          societyName: _societyName,
          title: 'Maintenance payment received',
          message:
              '${widget.user.name} · Flat ${values['flatNo']} · '
              '$month · ₹${amount.toStringAsFixed(0)}',
        );
      } catch (error) {
        notificationWarning =
            'Payment recorded, but admin notification could not be saved: $error';
      }
      if (!mounted) return;
      setState(() {
        final paidRecord = {...?record, ...values};
        if (month == _currentMonth) {
          _maintenanceRecord = paidRecord;
        } else if (month == _nextMonth) {
          _nextMaintenanceRecord = paidRecord;
        }
        _isSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            notificationWarning ??
                '$month maintenance payment recorded as paid.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not record payment: $error')),
      );
    }
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.blueGrey.shade700)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentMethodSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Payment method',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _paymentMethod,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.account_balance_wallet_outlined),
          ),
          items: const [
            DropdownMenuItem(value: 'UPI', child: Text('UPI')),
            DropdownMenuItem(
              value: 'Debit / Credit Card',
              child: Text('Debit / Credit Card'),
            ),
            DropdownMenuItem(value: 'Net Banking', child: Text('Net Banking')),
          ],
          onChanged: _isSubmitting
              ? null
              : (value) {
                  if (value != null) {
                    setState(() => _paymentMethod = value);
                  }
                },
        ),
      ],
    );
  }

  Widget _payButton({
    required String month,
    required Map<String, dynamic>? record,
    required double amount,
    required bool isAdvancePayment,
  }) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: _isSubmitting
            ? null
            : () => _confirmPayment(month: month, record: record),
        icon: _isSubmitting
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.lock_outline),
        label: Text(
          _isSubmitting
              ? 'Processing...'
              : isAdvancePayment
              ? 'Pay for $month · ₹${amount.toStringAsFixed(0)}'
              : 'Pay ₹${amount.toStringAsFixed(0)}',
        ),
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          backgroundColor: const Color(0xFF167C67),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Pay Maintenance'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh maintenance amount',
            onPressed: _isLoading ? null : _loadMaintenanceRecord,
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
                      onPressed: _loadMaintenanceRecord,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : _maintenanceRecord == null
          ? const Center(child: Text('No maintenance bill found this month.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE0E7EA)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _societyName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Maintenance for $_currentMonth',
                        style: TextStyle(color: Colors.blueGrey.shade600),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        '₹${_amount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF167C67),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isPaid ? 'Paid in full' : 'Amount due',
                        style: TextStyle(color: Colors.blueGrey.shade600),
                      ),
                      const Divider(height: 24),
                      _detailRow('Resident', widget.user.name),
                      _detailRow(
                        'Flat / Wing',
                        [
                          if (widget.user.flatNo?.trim().isNotEmpty == true)
                            'Flat ${widget.user.flatNo!.trim()}',
                          if (widget.user.wing?.trim().isNotEmpty == true)
                            'Wing ${widget.user.wing!.trim()}',
                        ].join(' · '),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (_isPaid)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F8F3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.check_circle, color: Color(0xFF167C67)),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text('This month is already paid.'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _isNextMonthPaid
                              ? '$_nextMonth maintenance is already paid.'
                              : 'Would you like to pay for $_nextMonth?',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if (!_isNextMonthPaid) ...[
                          const SizedBox(height: 16),
                          _paymentMethodSelector(),
                          const SizedBox(height: 16),
                          _payButton(
                            month: _nextMonth,
                            record: _nextMaintenanceRecord,
                            amount:
                                (_nextMaintenanceRecord?['amount'] as num?)
                                    ?.toDouble() ??
                                _amount,
                            isAdvancePayment: true,
                          ),
                        ],
                      ],
                    ),
                  )
                else ...[
                  _paymentMethodSelector(),
                  const SizedBox(height: 18),
                  _payButton(
                    month: _currentMonth,
                    record: _maintenanceRecord,
                    amount: _amount,
                    isAdvancePayment: false,
                  ),
                ],
              ],
            ),
    );
  }
}
