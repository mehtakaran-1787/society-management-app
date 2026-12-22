import 'package:flutter/material.dart';

import '../../database/database_helper.dart';
import '../../models/user_model.dart';
import '../../services/admin_data_service.dart';

class ResidentEventsScreen extends StatefulWidget {
  final UserModel user;

  const ResidentEventsScreen({super.key, required this.user});

  @override
  State<ResidentEventsScreen> createState() => _ResidentEventsScreenState();
}

class _ResidentEventsScreenState extends State<ResidentEventsScreen> {
  final AdminDataService _dataService = AdminDataService();
  List<Map<String, dynamic>> _events = [];
  String? _adminName;
  bool _isLoading = true;
  String? _loadError;

  String get _societyName => widget.user.societyName?.trim().isNotEmpty == true
      ? widget.user.societyName!.trim()
      : 'Green Valley Society';

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final events = await _dataService.getRecords(
        AdminSection.events,
        _societyName,
      );
      String? adminName;
      try {
        final admins = await DatabaseHelper.instance.getUsersByRoleAndSociety(
          'Admin',
          _societyName,
        );
        if (admins.isNotEmpty) {
          final name = '${admins.first['name'] ?? ''}'.trim();
          if (name.isNotEmpty) adminName = name;
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _events = events;
        _adminName = adminName;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load events: $error';
        _isLoading = false;
      });
    }
  }

  Widget _buildEventCard(Map<String, dynamic> event) {
    final title = '${event['title'] ?? ''}'.trim();
    final eventDate = '${event['eventDate'] ?? ''}'.trim();
    final location = '${event['location'] ?? ''}'.trim();
    final details = '${event['details'] ?? ''}'.trim();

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
                const Icon(
                  Icons.calendar_month_outlined,
                  color: Color(0xFF7C5CFC),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title.isEmpty ? 'Society event' : title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (eventDate.isNotEmpty) ...[
              const SizedBox(height: 12),
              _eventDetail(Icons.event_outlined, eventDate),
            ],
            if (location.isNotEmpty) ...[
              const SizedBox(height: 8),
              _eventDetail(Icons.location_on_outlined, location),
            ],
            if (details.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(details),
            ],
            const SizedBox(height: 12),
            Text(
              'Posted by ${_adminName ?? 'Society Secretary'} '
              '(Society Secretary)',
              style: TextStyle(color: Colors.blueGrey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _eventDetail(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.blueGrey.shade600),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Events'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh events',
            onPressed: _isLoading ? null : _loadEvents,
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
                      onPressed: _loadEvents,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadEvents,
              child: _events.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 120),
                        Icon(
                          Icons.calendar_month_outlined,
                          size: 48,
                          color: Colors.blueGrey.shade300,
                        ),
                        const SizedBox(height: 12),
                        const Center(child: Text('No events posted yet.')),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _events.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) =>
                          _buildEventCard(_events[index]),
                    ),
            ),
    );
  }
}
