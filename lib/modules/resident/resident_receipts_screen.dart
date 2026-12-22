import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/admin_data_service.dart';

class ResidentReceiptsScreen extends StatefulWidget {
  final UserModel user;

  const ResidentReceiptsScreen({super.key, required this.user});

  @override
  State<ResidentReceiptsScreen> createState() => _ResidentReceiptsScreenState();
}

class _ResidentReceiptsScreenState extends State<ResidentReceiptsScreen> {
  final AdminDataService _dataService = AdminDataService();
  List<Map<String, dynamic>> _paidRecords = [];
  bool _isLoading = true;
  String? _loadError;

  String get _societyName => widget.user.societyName?.trim().isNotEmpty == true
      ? widget.user.societyName!.trim()
      : 'Green Valley Society';

  @override
  void initState() {
    super.initState();
    _loadPaidRecords();
  }

  Future<void> _loadPaidRecords() async {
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

      final sortedRecords = recordsByMonth.entries.toList()
        ..sort((first, second) => second.key.compareTo(first.key));
      if (!mounted) return;
      setState(() {
        _paidRecords = [for (final entry in sortedRecords) entry.value];
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load receipts: $error';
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
    final parts = '$value'.trim().toLowerCase().split(RegExp(r'\s+'));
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

  String _formatMonth(dynamic value) {
    final date = _parseMonth(value, DateTime.now().year);
    if (date == null) return '$value';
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

  Future<void> _openReceipt(Map<String, dynamic> record) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => MaintenanceReceiptScreen(
          user: widget.user,
          societyName: _societyName,
          record: record,
          monthLabel: _formatMonth(record['month']),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('My Receipts'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh receipts',
            onPressed: _isLoading ? null : _loadPaidRecords,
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
                      onPressed: _loadPaidRecords,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : _paidRecords.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No paid maintenance receipts are available this year.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.blueGrey.shade600),
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadPaidRecords,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _paidRecords.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final record = _paidRecords[index];
                  final amount = (record['amount'] as num?)?.toDouble() ?? 0;
                  return Card(
                    margin: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFE8F8F3),
                        child: Icon(
                          Icons.receipt_long_outlined,
                          color: Color(0xFF16A085),
                        ),
                      ),
                      title: Text(
                        _formatMonth(record['month']),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text('Paid maintenance'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('₹${amount.toStringAsFixed(0)}'),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: () => _openReceipt(record),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class MaintenanceReceiptScreen extends StatelessWidget {
  final UserModel user;
  final String societyName;
  final Map<String, dynamic> record;
  final String monthLabel;

  const MaintenanceReceiptScreen({
    super.key,
    required this.user,
    required this.societyName,
    required this.record,
    required this.monthLabel,
  });

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  String _residentUnit() {
    final flatNo = user.flatNo?.trim() ?? '';
    final wing = user.wing?.trim() ?? '';
    final details = [
      if (flatNo.isNotEmpty) 'Flat $flatNo',
      if (wing.isNotEmpty) 'Wing $wing',
    ];
    return details.isEmpty ? 'Not assigned' : details.join(' · ');
  }

  DateTime _issueDate(DateTime today) {
    final paidAt = DateTime.tryParse('${record['paidAt'] ?? ''}');
    if (paidAt != null) return paidAt;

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
    final parts = monthLabel.trim().split(RegExp(r'\s+'));
    final monthIndex = months.indexWhere(
      (month) => month.toLowerCase() == parts.first.toLowerCase(),
    );
    if (monthIndex < 0) return today;

    final year = parts.length > 1
        ? int.tryParse(parts[1]) ?? today.year
        : today.year;
    final month = monthIndex + 1;
    final monthLength = DateTime(year, month + 1, 0).day;
    final latestDay = year == today.year && month == today.month
        ? today.day
        : monthLength;
    final receiptSeed = int.tryParse(record['id']?.toString() ?? '') ?? 0;
    final day = receiptSeed.abs() % latestDay + 1;

    return DateTime(year, month, day);
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: TextStyle(color: Colors.blueGrey.shade700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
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

  @override
  Widget build(BuildContext context) {
    final amount = (record['amount'] as num?)?.toDouble() ?? 0;
    final receiptId = record['id']?.toString() ?? 'N/A';
    final now = DateTime.now();
    final issueDate = _issueDate(now);
    final receiptNumber =
        'MNT-${now.year}${now.month.toString().padLeft(2, '0')}-$receiptId';

    return Scaffold(
      backgroundColor: const Color(0xFFF0F3F5),
      appBar: AppBar(
        title: const Text('Maintenance Receipt'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFD8E0E4)),
                borderRadius: BorderRadius.circular(6),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 14,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const CircleAvatar(
                        backgroundColor: Color(0xFFE8F8F3),
                        child: Icon(Icons.apartment, color: Color(0xFF167C67)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              societyName,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'MAINTENANCE PAYMENT RECEIPT',
                              style: TextStyle(
                                fontSize: 11,
                                letterSpacing: 1,
                                color: Colors.blueGrey.shade600,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Divider(height: 1),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'PAYMENT RECEIVED',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF167C67),
                          fontSize: 12,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F8F3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'PAID',
                          style: TextStyle(
                            color: Color(0xFF167C67),
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _detailRow('Receipt No.', receiptNumber),
                  _detailRow('Issue Date', _formatDate(issueDate)),
                  const Divider(height: 18),
                  _detailRow('Received from', user.name),
                  _detailRow('Flat / Wing', _residentUnit()),
                  _detailRow('Maintenance period', monthLabel),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF3F8F6),
                      border: Border(
                        top: BorderSide(color: Color(0xFFB9D8CC)),
                        bottom: BorderSide(color: Color(0xFFB9D8CC)),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Maintenance charges paid',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '₹${amount.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF167C67),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'This receipt acknowledges payment of the maintenance '
                    'charges listed above.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blueGrey.shade600,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        SizedBox(
                          width: 130,
                          height: 34,
                          child: CustomPaint(
                            painter: _ReceiptSignaturePainter(),
                          ),
                        ),
                        Container(
                          width: 130,
                          height: 1,
                          color: const Color(0xFF9EADB4),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          'Society Secretary',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.blueGrey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReceiptSignaturePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = const Color(0xFF234C80)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final signature = Path()
      ..moveTo(size.width * 0.04, size.height * 0.78)
      ..cubicTo(
        size.width * 0.13,
        size.height * 0.63,
        size.width * 0.14,
        size.height * 0.18,
        size.width * 0.23,
        size.height * 0.15,
      )
      ..cubicTo(
        size.width * 0.35,
        size.height * 0.11,
        size.width * 0.22,
        size.height * 0.59,
        size.width * 0.12,
        size.height * 0.82,
      )
      ..cubicTo(
        size.width * 0.19,
        size.height * 0.77,
        size.width * 0.29,
        size.height * 0.53,
        size.width * 0.35,
        size.height * 0.46,
      )
      ..cubicTo(
        size.width * 0.40,
        size.height * 0.41,
        size.width * 0.38,
        size.height * 0.70,
        size.width * 0.43,
        size.height * 0.72,
      )
      ..cubicTo(
        size.width * 0.48,
        size.height * 0.73,
        size.width * 0.49,
        size.height * 0.42,
        size.width * 0.54,
        size.height * 0.43,
      )
      ..cubicTo(
        size.width * 0.60,
        size.height * 0.45,
        size.width * 0.52,
        size.height * 0.74,
        size.width * 0.61,
        size.height * 0.68,
      )
      ..cubicTo(
        size.width * 0.68,
        size.height * 0.63,
        size.width * 0.66,
        size.height * 0.43,
        size.width * 0.72,
        size.height * 0.47,
      )
      ..cubicTo(
        size.width * 0.78,
        size.height * 0.51,
        size.width * 0.69,
        size.height * 0.76,
        size.width * 0.79,
        size.height * 0.67,
      )
      ..cubicTo(
        size.width * 0.87,
        size.height * 0.60,
        size.width * 0.84,
        size.height * 0.34,
        size.width * 0.90,
        size.height * 0.36,
      )
      ..cubicTo(
        size.width * 0.97,
        size.height * 0.38,
        size.width * 0.89,
        size.height * 0.65,
        size.width * 0.98,
        size.height * 0.53,
      );

    final flourish = Path()
      ..moveTo(size.width * 0.08, size.height * 0.91)
      ..cubicTo(
        size.width * 0.29,
        size.height * 0.77,
        size.width * 0.52,
        size.height * 0.91,
        size.width * 0.72,
        size.height * 0.84,
      )
      ..cubicTo(
        size.width * 0.82,
        size.height * 0.81,
        size.width * 0.91,
        size.height * 0.82,
        size.width * 0.99,
        size.height * 0.72,
      );

    canvas.drawPath(signature, ink);
    canvas.drawPath(flourish, ink..strokeWidth = 1.1);
  }

  @override
  bool shouldRepaint(covariant _ReceiptSignaturePainter oldDelegate) => false;
}
