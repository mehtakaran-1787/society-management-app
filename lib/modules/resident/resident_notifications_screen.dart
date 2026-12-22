import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/admin_data_service.dart';

class ResidentNotificationsScreen extends StatefulWidget {
  final UserModel user;

  const ResidentNotificationsScreen({super.key, required this.user});

  @override
  State<ResidentNotificationsScreen> createState() =>
      _ResidentNotificationsScreenState();
}

class _ResidentNotificationsScreenState
    extends State<ResidentNotificationsScreen> {
  final AdminDataService _service = AdminDataService();
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  String? _loadError;

  String get _societyName => widget.user.societyName?.trim().isNotEmpty == true
      ? widget.user.societyName!.trim()
      : 'Society';

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final notifications = await _service.getActivityNotifications(
        _societyName,
      );
      if (!mounted) return;
      setState(() {
        _notifications = notifications.where(_isRelevantToResident).toList();
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load notifications: $error';
        _isLoading = false;
      });
    }
  }

  bool _isRelevantToResident(Map<String, dynamic> notification) {
    final title = '${notification['title'] ?? ''}';
    if (title.startsWith('Notice') || title.startsWith('Event')) return true;

    final message = '${notification['message'] ?? ''}';
    final name = widget.user.name.trim();
    return name.isNotEmpty && message.startsWith('$name · ');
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
          : RefreshIndicator(
              onRefresh: _loadNotifications,
              child: _notifications.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(
                          height: 280,
                          child: Center(child: Text('No notifications yet.')),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _notifications.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final notification = _notifications[index];
                        return Card(
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.notifications_active_outlined),
                            ),
                            title: Text(
                              '${notification['title'] ?? 'Activity'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${notification['message'] ?? ''}'),
                                  const SizedBox(height: 4),
                                  Text(
                                    _formatDateTime(notification['createdAt']),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
