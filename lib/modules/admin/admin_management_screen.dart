import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/widgets/user_avatar.dart';
import '../../models/user_model.dart';
import '../../services/admin_data_service.dart';

class AdminManagementScreen extends StatefulWidget {
  final UserModel admin;
  final AdminSection section;

  const AdminManagementScreen({
    super.key,
    required this.admin,
    required this.section,
  });

  @override
  State<AdminManagementScreen> createState() => _AdminManagementScreenState();
}

class _AdminManagementScreenState extends State<AdminManagementScreen> {
  final AdminDataService _service = AdminDataService();
  final TextEditingController _residentSearchController =
      TextEditingController();
  final TextEditingController _maintenanceSearchController =
      TextEditingController();
  List<Map<String, dynamic>> _records = [];
  String _residentSearchQuery = '';
  String _maintenanceSearchQuery = '';
  String _maintenanceStatus = 'Pending';
  late String _maintenanceMonth;
  final Set<int> _updatingComplaintIds = {};
  bool _isLoading = true;
  String? _loadError;
  Timer? _dayChangeTimer;

  String get _societyName => widget.admin.societyName?.trim().isNotEmpty == true
      ? widget.admin.societyName!.trim()
      : 'Society';

  bool get _isAdmin => widget.admin.role == 'Admin';

  bool _isReadOnlyVisitor(Map<String, dynamic> record) =>
      widget.section == AdminSection.visitors &&
      record['status'] == 'Checked Out';

  List<Map<String, dynamic>> get _filteredResidents {
    final query = _residentSearchQuery.trim().toLowerCase();
    if (query.isEmpty) return _records;
    return _records.where((record) {
      final name = '${record['name'] ?? ''}'.toLowerCase();
      final mobile = '${record['mobile'] ?? ''}'.toLowerCase();
      return name.contains(query) || mobile.contains(query);
    }).toList();
  }

  List<Map<String, dynamic>> get _maintenanceRecordsForSelectedStatus {
    final records = _records.where((record) {
      if ('${record['month'] ?? ''}' != _maintenanceMonth) return false;
      if (record['status'] != _maintenanceStatus) return false;
      final query = _maintenanceSearchQuery.trim().toLowerCase();
      if (query.isEmpty) return true;
      return '${record['residentName'] ?? ''}'.toLowerCase().contains(query) ||
          '${record['flatNo'] ?? ''}'.toLowerCase().contains(query);
    }).toList();
    records.sort(
      (first, second) => '${first['residentName'] ?? ''}'
          .trim()
          .toLowerCase()
          .compareTo('${second['residentName'] ?? ''}'.trim().toLowerCase()),
    );
    return records;
  }

  List<String> get _maintenanceMonths {
    final months =
        _records
            .map((record) => '${record['month'] ?? ''}'.trim())
            .where((month) => month.isNotEmpty)
            .toSet()
          ..add(_formatMaintenanceMonth(DateTime.now()));
    final sortedMonths = months.toList()
      ..sort((first, second) {
        final firstDate = _parseMaintenanceMonth(first);
        final secondDate = _parseMaintenanceMonth(second);
        if (firstDate == null) {
          if (secondDate != null) return 1;
          return second.compareTo(first);
        }
        if (secondDate == null) return -1;
        return secondDate.compareTo(firstDate);
      });
    return sortedMonths;
  }

  String get _title {
    switch (widget.section) {
      case AdminSection.residents:
        return 'Residents';
      case AdminSection.securityGuards:
        return 'Security Guards';
      case AdminSection.complaints:
        return 'Complaints';
      case AdminSection.maintenance:
        return 'Maintenance';
      case AdminSection.notices:
        return 'Notices';
      case AdminSection.events:
        return 'Events';
      case AdminSection.visitors:
        return widget.admin.role == 'Security Guard'
            ? 'Visitors History'
            : 'Visitors';
    }
  }

  IconData get _icon {
    switch (widget.section) {
      case AdminSection.residents:
      case AdminSection.securityGuards:
        return Icons.people_outline;
      case AdminSection.complaints:
        return Icons.report_problem_outlined;
      case AdminSection.maintenance:
        return Icons.currency_rupee;
      case AdminSection.notices:
        return Icons.campaign_outlined;
      case AdminSection.events:
        return Icons.calendar_month_outlined;
      case AdminSection.visitors:
        return Icons.directions_walk;
    }
  }

  @override
  void initState() {
    super.initState();
    _maintenanceMonth = _formatMaintenanceMonth(DateTime.now());
    _loadRecords();
    if (widget.section == AdminSection.visitors) {
      _scheduleDayChangeRefresh();
    }
  }

  static String _formatMaintenanceMonth(DateTime date) {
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

  static DateTime? _parseMaintenanceMonth(String value) {
    final parts = value.split(' ');
    if (parts.length != 2) return null;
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
    final month = monthNames.indexOf(parts[0]);
    final year = int.tryParse(parts[1]);
    if (month < 0 || year == null) return null;
    return DateTime(year, month + 1);
  }

  @override
  void dispose() {
    _dayChangeTimer?.cancel();
    _residentSearchController.dispose();
    _maintenanceSearchController.dispose();
    super.dispose();
  }

  void _scheduleDayChangeRefresh() {
    final now = DateTime.now();
    final nextDay = DateTime(now.year, now.month, now.day + 1);
    _dayChangeTimer = Timer(nextDay.difference(now), () {
      if (!mounted) return;
      setState(() {});
      _scheduleDayChangeRefresh();
    });
  }

  Future<void> _loadRecords() async {
    if ((widget.section == AdminSection.residents ||
            widget.section == AdminSection.securityGuards) &&
        !_isAdmin) {
      setState(() {
        _records = [];
        _loadError = 'Only admins can view $_title details.';
        _isLoading = false;
      });
      return;
    }
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final records = await _service.getRecords(widget.section, _societyName);
      if (!mounted) return;
      setState(() {
        _records = records;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load $_title: $error';
        _isLoading = false;
      });
    }
  }

  Future<void> _updateComplaintStatus(
    Map<String, dynamic> record,
    String status,
  ) async {
    final id = record['id'];
    if (id is! int) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not update complaint: missing ID.'),
        ),
      );
      return;
    }
    if (!_updatingComplaintIds.add(id)) return;
    setState(() {});

    try {
      await _service.saveRecord(AdminSection.complaints, _societyName, {
        'status': status,
      }, id: id);
      String? notificationWarning;
      try {
        final wing = '${record['wing'] ?? ''}'.trim();
        await _service.recordActivity(
          societyName: _societyName,
          title: 'Complaint status updated',
          message:
              '${record['residentName'] ?? 'Resident'} · '
              'Flat ${record['flatNo'] ?? ''}'
              '${wing.isEmpty ? '' : ' · Wing $wing'} · '
              '${record['title'] ?? 'Complaint'} is now $status.',
        );
      } catch (error) {
        notificationWarning =
            'Complaint updated, but notification could not be saved: $error';
      }
      if (!mounted) return;
      setState(() {
        record['status'] = status;
        _updatingComplaintIds.remove(id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(notificationWarning ?? 'Complaint marked $status.'),
        ),
      );
    } catch (error) {
      _updatingComplaintIds.remove(id);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update complaint status: $error')),
      );
    }
  }

  Future<void> _openEditor([Map<String, dynamic>? record]) async {
    if (record != null && _isReadOnlyVisitor(record)) return;
    if ((widget.section == AdminSection.residents ||
            widget.section == AdminSection.securityGuards) &&
        (!_isAdmin || record != null)) {
      return;
    }
    final fields = _fieldsFor(record);
    final controllers = {
      for (final field in fields)
        field.key: TextEditingController(
          text: field.key == 'password' && record != null
              ? ''
              : '${record?[field.key] ?? ''}',
        ),
    };
    var status = '${record?['status'] ?? _defaultStatus}';
    final formKey = GlobalKey<FormState>();

    final dialogRoute = DialogRoute<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            record == null ? 'Add $_title item' : 'Edit $_title item',
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final field in fields) ...[
                      TextFormField(
                        controller: controllers[field.key],
                        keyboardType: field.keyboardType,
                        obscureText: field.key == 'password',
                        maxLines: field.maxLines,
                        inputFormatters: field.key == 'amount'
                            ? [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d{0,2}'),
                                ),
                              ]
                            : field.key == 'memberCount'
                            ? [FilteringTextInputFormatter.digitsOnly]
                            : null,
                        decoration: InputDecoration(
                          labelText: field.label,
                          prefixIcon: Icon(field.icon),
                        ),
                        validator: (value) {
                          if (field.required &&
                              (value == null || value.trim().isEmpty)) {
                            return '${field.label} is required';
                          }
                          if (field.key == 'email' &&
                              value != null &&
                              value.trim().isNotEmpty &&
                              !RegExp(
                                r'^[\w.-]+@([\w-]+\.)+[\w-]{2,}$',
                              ).hasMatch(value.trim())) {
                            return 'Enter a valid email';
                          }
                          if (field.key == 'password' &&
                              value != null &&
                              value.isNotEmpty &&
                              value.length < 6) {
                            return 'Use at least 6 characters';
                          }
                          if (field.key == 'mobile' &&
                              value != null &&
                              value.trim().isNotEmpty &&
                              !RegExp(
                                r'^\+?[0-9]{7,15}$',
                              ).hasMatch(value.trim())) {
                            return 'Enter a valid phone number';
                          }
                          if (field.key == 'amount' &&
                              value != null &&
                              (double.tryParse(value.trim()) == null ||
                                  double.parse(value.trim()) <= 0)) {
                            return 'Enter an amount greater than zero';
                          }
                          if (field.key == 'memberCount' &&
                              (int.tryParse(value?.trim() ?? '') ?? 0) < 1) {
                            return 'Enter at least 1 member';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (_hasStatus)
                      DropdownButtonFormField<String>(
                        initialValue: status,
                        decoration: const InputDecoration(
                          labelText: 'Status',
                          prefixIcon: Icon(Icons.flag_outlined),
                        ),
                        items: _statuses
                            .map(
                              (item) => DropdownMenuItem(
                                value: item,
                                child: Text(item),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() => status = value);
                          }
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final values = <String, dynamic>{
                  for (final field in fields)
                    if (field.key != 'password' ||
                        record == null ||
                        controllers[field.key]!.text.isNotEmpty)
                      field.key: field.key == 'amount'
                          ? double.parse(controllers[field.key]!.text.trim())
                          : field.key == 'memberCount'
                          ? int.parse(controllers[field.key]!.text.trim())
                          : controllers[field.key]!.text.trim(),
                  if (_hasStatus) 'status': status,
                };
                if (widget.section == AdminSection.residents &&
                    record != null) {
                  values['password'] = record['password'];
                }
                if (widget.section == AdminSection.residents &&
                    record != null) {
                  values['profileImagePath'] = record['profileImagePath'];
                }

                try {
                  await _service.saveRecord(
                    widget.section,
                    _societyName,
                    values,
                    id: record?['id'] as int?,
                  );
                  if (widget.section == AdminSection.visitors &&
                      widget.admin.role == 'Security Guard' &&
                      record != null) {
                    try {
                      final isCheckout =
                          record['status'] != 'Checked Out' &&
                          values['status'] == 'Checked Out';
                      await _service.recordActivity(
                        societyName: _societyName,
                        title: isCheckout
                            ? 'Visitor checked out'
                            : 'Visitor record updated',
                        message:
                            '${values['visitorName'] ?? record['visitorName']} · '
                            'Flat ${values['flatNo'] ?? record['flatNo']} · '
                            'Purpose: ${values['purpose'] ?? record['purpose'] ?? 'Not specified'}',
                      );
                    } catch (error) {
                      if (dialogContext.mounted) {
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Visitor record saved, but admin notification could not be saved: $error',
                            ),
                          ),
                        );
                      }
                    }
                  }
                  if (widget.section == AdminSection.notices ||
                      widget.section == AdminSection.events) {
                    try {
                      await _service.recordActivity(
                        societyName: _societyName,
                        title:
                            '${widget.section == AdminSection.notices ? 'Notice' : 'Event'} '
                            '${record == null ? 'added' : 'updated'}',
                        message:
                            '${values['title'] ?? 'Society update'}'
                            '${values['details'] == null ? '' : ' · ${values['details']}'}',
                      );
                    } catch (error) {
                      if (dialogContext.mounted) {
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Update saved, but resident notification could not be saved: $error',
                            ),
                          ),
                        );
                      }
                    }
                  }
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, true);
                  }
                } catch (error) {
                  if (!dialogContext.mounted) return;
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(content: Text('Could not save record: $error')),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    final saved = await Navigator.of(
      context,
      rootNavigator: true,
    ).push(dialogRoute);
    await dialogRoute.completed;

    for (final controller in controllers.values) {
      controller.dispose();
    }
    if (saved == true) {
      await _loadRecords();
    }
  }

  List<_AdminField> _fieldsFor(Map<String, dynamic>? record) {
    switch (widget.section) {
      case AdminSection.residents:
        return [
          _AdminField('name', 'Full name', Icons.person),
          _AdminField(
            'email',
            'Email',
            Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
          ),
          _AdminField(
            'mobile',
            'Mobile number',
            Icons.phone_outlined,
            keyboardType: TextInputType.phone,
          ),
          _AdminField('flatNo', 'Flat number', Icons.home_outlined),
          _AdminField(
            'wing',
            'Wing (optional)',
            Icons.apartment_outlined,
            required: false,
          ),
          _AdminField(
            'memberCount',
            'Total number of members',
            Icons.people_outline,
            keyboardType: TextInputType.number,
          ),
          if (record == null)
            _AdminField('password', 'Initial password', Icons.lock_outline),
        ];
      case AdminSection.securityGuards:
        return [
          _AdminField('name', 'Full name', Icons.person),
          _AdminField(
            'email',
            'Email',
            Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
          ),
          _AdminField(
            'mobile',
            'Mobile number',
            Icons.phone_outlined,
            keyboardType: TextInputType.phone,
          ),
          _AdminField('employeeId', 'Employee ID', Icons.badge_outlined),
          _AdminField('password', 'Initial password', Icons.lock_outline),
        ];
      case AdminSection.complaints:
        return [
          _AdminField('residentName', 'Resident name', Icons.person_outline),
          _AdminField('flatNo', 'Flat number', Icons.home_outlined),
          _AdminField('title', 'Complaint title', Icons.subject),
          _AdminField('details', 'Details', Icons.notes, maxLines: 3),
        ];
      case AdminSection.maintenance:
        return [
          _AdminField('residentName', 'Resident name', Icons.person_outline),
          _AdminField('flatNo', 'Flat number', Icons.home_outlined),
          _AdminField('month', 'Billing month', Icons.calendar_month),
          _AdminField(
            'amount',
            'Amount',
            Icons.currency_rupee,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ];
      case AdminSection.notices:
        return [
          _AdminField('title', 'Notice title', Icons.campaign_outlined),
          _AdminField('details', 'Notice details', Icons.notes, maxLines: 4),
        ];
      case AdminSection.events:
        return [
          _AdminField('title', 'Event name', Icons.event_outlined),
          _AdminField('eventDate', 'Event date', Icons.calendar_month),
          _AdminField('location', 'Location', Icons.location_on_outlined),
          _AdminField('details', 'Event details', Icons.notes, maxLines: 4),
        ];
      case AdminSection.visitors:
        return [
          _AdminField('visitorName', 'Visitor name', Icons.person_outline),
          _AdminField(
            'mobile',
            'Mobile number',
            Icons.phone_outlined,
            keyboardType: TextInputType.phone,
          ),
          _AdminField('flatNo', 'Flat number', Icons.home_outlined),
          _AdminField(
            'memberCount',
            'Number of members',
            Icons.people_outline,
            keyboardType: TextInputType.number,
          ),
          _AdminField('purpose', 'Purpose of visit', Icons.info_outline),
        ];
    }
  }

  String get _defaultStatus {
    switch (widget.section) {
      case AdminSection.complaints:
        return 'Open';
      case AdminSection.maintenance:
        return 'Pending';
      case AdminSection.visitors:
        return 'Expected';
      case AdminSection.residents:
      case AdminSection.securityGuards:
      case AdminSection.notices:
      case AdminSection.events:
        return '';
    }
  }

  List<String> get _statuses {
    switch (widget.section) {
      case AdminSection.complaints:
        return ['Open', 'In Progress', 'Completed'];
      case AdminSection.maintenance:
        return ['Pending', 'Paid', 'Overdue'];
      case AdminSection.visitors:
        return ['Checked In', 'Checked Out'];
      case AdminSection.residents:
      case AdminSection.securityGuards:
      case AdminSection.notices:
      case AdminSection.events:
        return [];
    }
  }

  bool get _hasStatus => _statuses.isNotEmpty;

  Future<void> _confirmDelete(Map<String, dynamic> record) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${_title.toLowerCase()} item?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await _service.deleteRecord(
        widget.section,
        record['id'] as int,
        _societyName,
      );
      if (widget.section == AdminSection.visitors &&
          widget.admin.role == 'Security Guard') {
        try {
          await _service.recordActivity(
            societyName: _societyName,
            title: 'Visitor record deleted',
            message:
                '${record['visitorName'] ?? 'Visitor'} · '
                'Flat ${record['flatNo'] ?? ''} · '
                'Purpose: ${record['purpose'] ?? 'Not specified'}',
          );
        } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Visitor record deleted, but admin notification could not be saved: $error',
                ),
              ),
            );
          }
        }
      }
      if (widget.section == AdminSection.notices ||
          widget.section == AdminSection.events) {
        try {
          await _service.recordActivity(
            societyName: _societyName,
            title:
                '${widget.section == AdminSection.notices ? 'Notice' : 'Event'} removed',
            message: '${record['title'] ?? 'Society update'}',
          );
        } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Update removed, but resident notification could not be saved: $error',
                ),
              ),
            );
          }
        }
      }
      await _loadRecords();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete record: $error')),
      );
    }
  }

  String _primaryText(Map<String, dynamic> record) {
    switch (widget.section) {
      case AdminSection.residents:
        return '${record['name']}';
      case AdminSection.securityGuards:
        return '${record['name']}';
      case AdminSection.complaints:
      case AdminSection.notices:
        return '${record['title']}';
      case AdminSection.events:
        return '${record['title']}';
      case AdminSection.maintenance:
        return '${record['residentName']} · ${record['month']}';
      case AdminSection.visitors:
        return '${record['visitorName']}';
    }
  }

  String _secondaryText(Map<String, dynamic> record) {
    switch (widget.section) {
      case AdminSection.residents:
        return 'Flat ${record['flatNo']}${_wingSuffix(record)} · '
            '${record['mobile']} · ${record['email']}';
      case AdminSection.securityGuards:
        return 'Employee ID ${record['employeeId']} · '
            '${record['mobile']} · ${record['email']}';
      case AdminSection.complaints:
        final wing = '${record['wing'] ?? ''}'.trim();
        return 'Flat ${record['flatNo']}'
            '${wing.isEmpty ? '' : ' · Wing $wing'}'
            ' · ${record['residentName']} · '
            '${record['category'] ?? 'Other'}\n'
            '${record['details']}';
      case AdminSection.maintenance:
        return 'Flat ${record['flatNo']} · '
            '₹${record['amount']} · ${record['status']}';
      case AdminSection.notices:
        return '${record['details']}';
      case AdminSection.events:
        return '${record['eventDate']} · ${record['location']}\n'
            '${record['details']}';
      case AdminSection.visitors:
        final memberCount = int.tryParse('${record['memberCount'] ?? 1}') ?? 1;
        final details = StringBuffer(
          'Flat ${record['flatNo']} · ${record['purpose']} · '
          '${memberCount == 1 ? '1 member' : '$memberCount members'} · '
          '${record['mobile']} · ${record['status']}',
        );
        final entryTime = _formatVisitorDateTime(record['createdAt']);
        if (entryTime != null) details.write('\nEntry: $entryTime');
        final exitTime = _formatVisitorDateTime(record['checkedOutAt']);
        if (exitTime != null) details.write('\nExit: $exitTime');
        return details.toString();
    }
  }

  String? _formatVisitorDateTime(dynamic value) {
    final dateTime = DateTime.tryParse('${value ?? ''}')?.toLocal();
    if (dateTime == null) return null;
    final hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour < 12 ? 'AM' : 'PM';
    return '${dateTime.day.toString().padLeft(2, '0')}/'
        '${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year} '
        '$hour:$minute $period';
  }

  String _wingSuffix(Map<String, dynamic> record) {
    final wing = record['wing'];
    return wing == null || '$wing'.trim().isEmpty ? '' : ', $wing';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Resolved':
      case 'Completed':
      case 'Paid':
      case 'Checked Out':
        return Colors.green;
      case 'In Progress':
      case 'Checked In':
      case 'Expected':
        return Colors.blue;
      case 'Overdue':
      case 'Denied':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed:
                _isLoading ||
                    ((widget.section == AdminSection.residents ||
                            widget.section == AdminSection.securityGuards) &&
                        !_isAdmin)
                ? null
                : _loadRecords,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton:
          widget.section != AdminSection.maintenance &&
              widget.section != AdminSection.complaints &&
              widget.section != AdminSection.visitors &&
              ((widget.section != AdminSection.residents &&
                      widget.section != AdminSection.securityGuards) ||
                  _isAdmin)
          ? FloatingActionButton.extended(
              onPressed: () => _openEditor(),
              icon: const Icon(Icons.add),
              label: Text(
                widget.section == AdminSection.residents
                    ? 'Add resident'
                    : widget.section == AdminSection.securityGuards
                    ? 'Add security guard'
                    : 'Add $_title item',
              ),
            )
          : null,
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
                      onPressed: _loadRecords,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : widget.section == AdminSection.residents
          ? RefreshIndicator(
              onRefresh: _loadRecords,
              child: _buildResidentsList(),
            )
          : widget.section == AdminSection.maintenance
          ? _buildMaintenancePage()
          : widget.section == AdminSection.visitors
          ? RefreshIndicator(
              onRefresh: _loadRecords,
              child: _buildVisitorHistoryList(),
            )
          : _records.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_icon, size: 52, color: Colors.blueGrey),
                    const SizedBox(height: 12),
                    Text('No $_title records yet.'),
                    if (widget.section != AdminSection.visitors &&
                        widget.section != AdminSection.complaints) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Use the button below to add the first record.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadRecords,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                itemCount: _records.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final record = _records[index];
                  if (widget.section == AdminSection.residents ||
                      widget.section == AdminSection.securityGuards) {
                    return _personCard(record);
                  }
                  return _buildRecordCard(record);
                },
              ),
            ),
    );
  }

  Widget _buildVisitorHistoryList() {
    final recordsByDate = <DateTime, List<Map<String, dynamic>>>{};
    final undatedRecords = <Map<String, dynamic>>[];

    for (final record in _records) {
      final entryDate = DateTime.tryParse(
        '${record['createdAt'] ?? ''}',
      )?.toLocal();
      if (entryDate == null) {
        undatedRecords.add(record);
        continue;
      }

      final date = DateTime(entryDate.year, entryDate.month, entryDate.day);
      recordsByDate.putIfAbsent(date, () => []).add(record);
    }

    final dates = recordsByDate.keys.toList()
      ..sort((first, second) => second.compareTo(first));
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    if (_records.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(
            height: 280,
            child: Center(child: Text('No visitor records yet.')),
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      children: [
        for (final date in dates) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
            child: Text(
              _visitorDateHeading(date, todayDate),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          for (final record in recordsByDate[date]!) _buildRecordCard(record),
        ],
        if (undatedRecords.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 8, 4, 4),
            child: Text(
              'Date unavailable',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          for (final record in undatedRecords) _buildRecordCard(record),
        ],
      ],
    );
  }

  String _visitorDateHeading(DateTime date, DateTime today) {
    final dayDifference = DateTime.utc(
      today.year,
      today.month,
      today.day,
    ).difference(DateTime.utc(date.year, date.month, date.day)).inDays;
    if (dayDifference == 0) return 'Today';
    if (dayDifference == 1) return 'Yesterday';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Widget _buildRecordCard(Map<String, dynamic> record) {
    final status = record['status'] as String?;
    return Card(
      child: ListTile(
        leading: CircleAvatar(child: Icon(_icon)),
        title: Text(
          _primaryText(record),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        isThreeLine:
            status != null ||
            widget.section == AdminSection.complaints ||
            widget.section == AdminSection.notices,
        trailing: widget.section == AdminSection.complaints
            ? null
            : PopupMenuButton<String>(
                onSelected: (action) {
                  if (action == 'edit') {
                    _openEditor(record);
                  } else {
                    _confirmDelete(record);
                  }
                },
                itemBuilder: (_) => [
                  if (!_isReadOnlyVisitor(record))
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
        onTap:
            widget.section == AdminSection.complaints ||
                _isReadOnlyVisitor(record)
            ? null
            : () => _openEditor(record),
        subtitle: widget.section == AdminSection.complaints
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    _complaintResidentLocation(record),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${record['category'] ?? 'Other'} · '
                    '${record['details'] ?? ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (status != null) ...[
                    const SizedBox(height: 6),
                    _statusBadge(status == 'Resolved' ? 'Completed' : status),
                  ],
                  if (widget.section == AdminSection.complaints &&
                      _isAdmin) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      key: ValueKey(
                        '${record['id']}-${record['status']}-'
                        '${_updatingComplaintIds.contains(record['id'])}',
                      ),
                      initialValue: status == 'Resolved'
                          ? 'Completed'
                          : _statuses.contains(status)
                          ? status
                          : 'Open',
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Update status',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: _statuses
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(),
                      onChanged: _updatingComplaintIds.contains(record['id'])
                          ? null
                          : (value) {
                              if (value != null && value != status) {
                                _updateComplaintStatus(record, value);
                              }
                            },
                    ),
                  ],
                ],
              )
            : status == null
            ? Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                  _secondaryText(record),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    _secondaryText(record),
                    maxLines: widget.section == AdminSection.visitors ? 4 : 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  _statusBadge(status),
                ],
              ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
    );
  }

  String _complaintResidentLocation(Map<String, dynamic> record) {
    final wing = '${record['wing'] ?? ''}'.trim();
    return '${record['residentName']} · Flat ${record['flatNo']}'
        '${wing.isEmpty ? '' : ' · Wing $wing'}';
  }

  Widget _statusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: _statusColor(status).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: _statusColor(status),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildMaintenancePage() {
    final selectedMonthRecords = _records.where(
      (record) => '${record['month'] ?? ''}' == _maintenanceMonth,
    );
    final paidCount = selectedMonthRecords
        .where((record) => record['status'] == 'Paid')
        .length;
    final pendingCount = selectedMonthRecords
        .where((record) => record['status'] == 'Pending')
        .length;
    final visibleRecords = _maintenanceRecordsForSelectedStatus;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: DropdownButtonFormField<String>(
            initialValue: _maintenanceMonth,
            decoration: const InputDecoration(
              labelText: 'Select month',
              prefixIcon: Icon(Icons.calendar_month),
              border: OutlineInputBorder(),
            ),
            items: _maintenanceMonths
                .map(
                  (month) => DropdownMenuItem(value: month, child: Text(month)),
                )
                .toList(),
            onChanged: (month) {
              if (month != null) {
                setState(() => _maintenanceMonth = month);
              }
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: _maintenanceSectionButton(
                  label: 'Pending',
                  count: pendingCount,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _maintenanceSectionButton(
                  label: 'Paid',
                  count: paidCount,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: TextField(
            controller: _maintenanceSearchController,
            onChanged: (value) =>
                setState(() => _maintenanceSearchQuery = value),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search by resident name or flat number',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _maintenanceSearchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _maintenanceSearchController.clear();
                        setState(() => _maintenanceSearchQuery = '');
                      },
                      icon: const Icon(Icons.clear),
                    ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.blueGrey.shade100),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.blueGrey.shade100),
              ),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadRecords,
            child: visibleRecords.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 120),
                      Icon(
                        Icons.currency_rupee,
                        size: 48,
                        color: Colors.blueGrey.shade300,
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          _maintenanceSearchQuery.trim().isEmpty
                              ? 'No $_maintenanceStatus records yet.'
                              : 'No matching $_maintenanceStatus records.',
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: visibleRecords.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final record = visibleRecords[index];
                      final status = record['status'] as String;
                      final wing = '${record['wing'] ?? ''}'.trim();
                      return Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _statusColor(
                              status,
                            ).withValues(alpha: 0.12),
                            child: Icon(
                              Icons.currency_rupee,
                              color: _statusColor(status),
                            ),
                          ),
                          title: Text(
                            '${record['residentName']}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            'Flat ${record['flatNo']}'
                            '${wing.isEmpty ? '' : ' · Wing $wing'}'
                            ' · ${record['month']}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Text(
                            '₹${(record['amount'] as num).toStringAsFixed(0)}',
                            style: TextStyle(
                              color: _statusColor(status),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _maintenanceSectionButton({
    required String label,
    required int count,
  }) {
    final selected = _maintenanceStatus == label;
    final text = '$label ($count)';
    return selected
        ? FilledButton(
            onPressed: () => setState(() => _maintenanceStatus = label),
            child: Text(text),
          )
        : OutlinedButton(
            onPressed: () => setState(() => _maintenanceStatus = label),
            child: Text(text),
          );
  }

  Widget _buildResidentsList() {
    final residents = _filteredResidents;
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      itemCount: residents.isEmpty ? 3 : residents.length + 2,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Card(
            margin: EdgeInsets.zero,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.blueGrey.shade50),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 25,
                    backgroundColor: Color(0xFFE8F1FF),
                    child: Icon(Icons.people_outline, color: Color(0xFF1565C0)),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Text(
                      'No. of Owners of the Flats',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${_records.length}',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: const Color(0xFF1565C0),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        if (index == 1) {
          return TextField(
            controller: _residentSearchController,
            onChanged: (value) => setState(() => _residentSearchQuery = value),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search by name or mobile number',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _residentSearchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _residentSearchController.clear();
                        setState(() => _residentSearchQuery = '');
                      },
                      icon: const Icon(Icons.clear),
                    ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.blueGrey.shade100),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.blueGrey.shade100),
              ),
            ),
          );
        }
        if (residents.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Column(
              children: [
                Icon(
                  _records.isEmpty ? _icon : Icons.search_off,
                  size: 44,
                  color: Colors.blueGrey,
                ),
                const SizedBox(height: 10),
                Text(
                  _records.isEmpty
                      ? 'No residents yet.'
                      : 'No residents match your search.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }
        return _personCard(residents[index - 2]);
      },
    );
  }

  Widget _personCard(Map<String, dynamic> record) {
    final resident = UserModel.fromMap(record);
    final isResident = widget.section == AdminSection.residents;
    final flat = resident.flatNo?.trim() ?? '';
    final wing = resident.wing?.trim() ?? '';
    final locationLabel = isResident
        ? [
            if (flat.isNotEmpty) 'Flat $flat',
            if (wing.isNotEmpty) 'Wing $wing',
          ].join(' · ')
        : 'Employee ID ${resident.employeeId?.trim().isNotEmpty == true ? resident.employeeId : 'Not assigned'}';

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.blueGrey.shade50),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                UserAvatar(
                  user: resident,
                  radius: 28,
                  backgroundColor: const Color(0xFFE8F1FF),
                  foregroundColor: const Color(0xFF1565C0),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        resident.name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        locationLabel.isEmpty
                            ? 'Flat not assigned'
                            : locationLabel,
                        style: TextStyle(
                          color: Colors.blueGrey.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1),
            ),
            _residentDetailRow(
              icon: Icons.email_outlined,
              label: 'Email',
              value: resident.email,
            ),
            const SizedBox(height: 12),
            _residentDetailRow(
              icon: Icons.phone_outlined,
              label: 'Mobile',
              value: resident.mobile,
            ),
            const SizedBox(height: 12),
            _residentDetailRow(
              icon: Icons.people_outline,
              label: 'Members',
              value: '${resident.memberCount}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _residentDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: const Color(0xFF1565C0)),
        const SizedBox(width: 10),
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 13),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value.isEmpty ? 'Not provided' : value,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}

class _AdminField {
  final String key;
  final String label;
  final IconData icon;
  final bool required;
  final TextInputType keyboardType;
  final int maxLines;

  const _AdminField(
    this.key,
    this.label,
    this.icon, {
    this.required = true,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
  });
}
