import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/admin_data_service.dart';

class AdminNotificationsScreen extends StatefulWidget {
  final UserModel admin;

  const AdminNotificationsScreen({super.key, required this.admin});

  @override
  State<AdminNotificationsScreen> createState() =>
      _AdminNotificationsScreenState();
}

class _AdminNotificationsScreenState extends State<AdminNotificationsScreen> {
  final AdminDataService _service = AdminDataService();
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  String? _loadError;
  Timer? _expiryTimer;

  String get _societyName => widget.admin.societyName?.trim().isNotEmpty == true
      ? widget.admin.societyName!.trim()
      : 'Society';

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    _expiryTimer?.cancel();
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final results = await Future.wait([
        _service.getActivityNotifications(_societyName),
        _service.getRecords(AdminSection.visitors, _societyName),
      ]);
      final visitorRecords = results[1];
      final notifications = results[0]
          .map(
            (notification) =>
                _includeVisitorPurpose(notification, visitorRecords),
          )
          .toList();
      await _service.markActivityNotificationsRead(_societyName);
      if (!mounted) return;
      setState(() {
        _notifications = notifications
            .map((notification) => {...notification, 'isRead': 1})
            .toList();
        _isLoading = false;
      });
      _scheduleExpiry(notifications);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load notifications: $error';
        _isLoading = false;
      });
    }
  }

  Map<String, dynamic> _includeVisitorPurpose(
    Map<String, dynamic> notification,
    List<Map<String, dynamic>> visitorRecords,
  ) {
    final message = '${notification['message'] ?? ''}';
    if (!'${notification['title'] ?? ''}'.startsWith('Visitor') ||
        RegExp(r'Purpose:\s*\S').hasMatch(message)) {
      return notification;
    }

    final matchingVisitors = visitorRecords.where((visitor) {
      final prefix =
          '${visitor['visitorName'] ?? ''} · Flat ${visitor['flatNo'] ?? ''}';
      return prefix.trim().isNotEmpty && message.startsWith(prefix);
    });
    final notificationTime = DateTime.tryParse(
      '${notification['createdAt'] ?? ''}',
    );
    Map<String, dynamic>? closestVisitor;
    var closestDifference = const Duration(days: 2);
    for (final visitor in matchingVisitors) {
      final visitorTimes = [
        DateTime.tryParse('${visitor['createdAt'] ?? ''}'),
        DateTime.tryParse('${visitor['checkedOutAt'] ?? ''}'),
      ].whereType<DateTime>();
      for (final visitorTime in visitorTimes) {
        if (notificationTime == null) continue;
        final difference = notificationTime.difference(visitorTime).abs();
        if (difference < closestDifference) {
          closestDifference = difference;
          closestVisitor = visitor;
        }
      }
    }
    final purpose = '${closestVisitor?['purpose'] ?? ''}'.trim();
    if (purpose.isEmpty) return notification;
    return {...notification, 'message': '$message · Purpose: $purpose'};
  }

  String? _purposeFromMessage(String message) {
    final purposeIndex = message.indexOf('Purpose:');
    if (purposeIndex == -1) return null;
    return message.substring(purposeIndex + 'Purpose:'.length).trim();
  }

  String _visitorDetailsFromMessage(String message) {
    final purposeIndex = message.indexOf(' · Purpose:');
    return purposeIndex == -1 ? message : message.substring(0, purposeIndex);
  }

  void _scheduleExpiry(List<Map<String, dynamic>> notifications) {
    _expiryTimer?.cancel();
    DateTime? nextExpiry;
    for (final notification in notifications) {
      final createdAt = DateTime.tryParse(
        '${notification['createdAt'] ?? ''}',
      )?.toLocal();
      if (createdAt == null) continue;
      final expiresAt = createdAt.add(const Duration(hours: 24));
      if (nextExpiry == null || expiresAt.isBefore(nextExpiry)) {
        nextExpiry = expiresAt;
      }
    }
    if (nextExpiry == null) return;
    final delay = nextExpiry.difference(DateTime.now());
    _expiryTimer = Timer(
      delay.isNegative ? Duration.zero : delay,
      _loadNotifications,
    );
  }

  Future<void> _removeNotification(Map<String, dynamic> notification) async {
    final id = notification['id'];
    if (id is! int) {
      _showMessage('Could not remove notification: invalid notification ID.');
      return;
    }
    try {
      final deleted = await _service.deleteActivityNotification(
        id,
        _societyName,
      );
      if (!mounted) return;
      if (deleted != 1) {
        _showMessage('This notification was already removed.');
        await _loadNotifications();
        return;
      }
      setState(() {
        _notifications.removeWhere((item) => item['id'] == id);
      });
      _showMessage('Notification removed.');
      _scheduleExpiry(_notifications);
    } catch (error) {
      if (mounted) _showMessage('Could not remove notification: $error');
    }
  }

  Future<void> _removeAllNotifications() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove all notifications?'),
        content: const Text(
          'This will permanently remove all notifications for this society.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove all'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _service.deleteAllActivityNotifications(_societyName);
      if (!mounted) return;
      _expiryTimer?.cancel();
      setState(() => _notifications = []);
      _showMessage('All notifications removed.');
    } catch (error) {
      if (mounted) _showMessage('Could not remove notifications: $error');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDateTime(dynamic value) {
    final dateTime = DateTime.tryParse('${value ?? ''}')?.toLocal();
    if (dateTime == null) return 'Time unavailable';
    final hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour < 12 ? 'AM' : 'PM';
    return '${dateTime.day.toString().padLeft(2, '0')}/'
        '${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year} '
        '$hour:$minute $period';
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Refresh notifications',
            onPressed: _isLoading ? null : _loadNotifications,
            icon: const Icon(Icons.refresh),
          ),
          if (!_isLoading && _notifications.isNotEmpty)
            IconButton(
              tooltip: 'Remove all notifications',
              onPressed: _removeAllNotifications,
              icon: const Icon(Icons.delete_sweep_outlined),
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
                      onPressed: _loadNotifications,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  child: Text(
                    'Notifications will be removed automatically after 24 hours.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _loadNotifications,
                    child: _notifications.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              SizedBox(
                                height: 280,
                                child: Center(
                                  child: Text('No notifications yet.'),
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16),
                            itemCount: _notifications.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final notification = _notifications[index];
                              final message =
                                  '${notification['message'] ?? ''}';
                              final purpose = _purposeFromMessage(message);
                              return Card(
                                margin: EdgeInsets.zero,
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.only(top: 2),
                                        child: CircleAvatar(
                                          child: Icon(
                                            Icons.notifications_active_outlined,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${notification['title'] ?? 'Activity'}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _visitorDetailsFromMessage(
                                                message,
                                              ),
                                            ),
                                            if (purpose != null &&
                                                purpose.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(
                                                'Purpose of visit: $purpose',
                                              ),
                                            ],
                                            const SizedBox(height: 4),
                                            Text(
                                              _formatDateTime(
                                                notification['createdAt'],
                                              ),
                                              style: Theme.of(
                                                context,
                                              ).textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Remove notification',
                                        onPressed: () =>
                                            _removeNotification(notification),
                                        icon: const Icon(Icons.delete_outline),
                                      ),
                                    ],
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
