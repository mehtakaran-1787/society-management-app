import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../database/database_helper.dart';
import '../../models/user_model.dart';

class SecurityEmergencyContactsScreen extends StatefulWidget {
  final UserModel user;

  const SecurityEmergencyContactsScreen({super.key, required this.user});

  @override
  State<SecurityEmergencyContactsScreen> createState() =>
      _SecurityEmergencyContactsScreenState();
}

class _SecurityEmergencyContactsScreenState
    extends State<SecurityEmergencyContactsScreen> {
  List<Map<String, dynamic>> _admins = [];
  List<Map<String, dynamic>> _guards = [];
  bool _isLoading = true;
  String? _loadError;

  String get _societyName => widget.user.societyName?.trim().isNotEmpty == true
      ? widget.user.societyName!.trim()
      : 'Society';

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final results = await Future.wait([
        DatabaseHelper.instance.getUsersByRoleAndSociety('Admin', _societyName),
        DatabaseHelper.instance.getUsersByRoleAndSociety(
          'Security Guard',
          _societyName,
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _admins = results[0];
        _guards = results[1];
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load contacts: $error';
        _isLoading = false;
      });
    }
  }

  Future<void> _callNumber(String phone, String name) async {
    try {
      final launched = await launchUrl(
        Uri(scheme: 'tel', path: phone),
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not call $name ($phone).')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not call $name ($phone).')));
    }
  }

  Widget _contactCard({
    required String title,
    required String name,
    required String? phone,
    required IconData icon,
    required Color color,
    bool canCall = true,
  }) {
    final hasNumber = phone?.trim().isNotEmpty == true;
    final contactName = name.trim();
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(
          hasNumber
              ? contactName.isEmpty
                    ? phone!.trim()
                    : '$contactName\n${phone!.trim()}'
              : contactName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        isThreeLine: hasNumber,
        trailing: hasNumber && canCall
            ? IconButton(
                tooltip: 'Open dialer for $title',
                onPressed: () => _callNumber(phone!.trim(), title),
                icon: Icon(Icons.call, color: color),
              )
            : const Icon(Icons.info_outline, color: Colors.blueGrey),
      ),
    );
  }

  List<Widget> _contactCards() {
    final secretary = _admins.isEmpty ? null : _admins.first;
    return [
      _contactCard(
        title: 'Society Secretary',
        name: '${secretary?['name'] ?? 'No secretary registered'}',
        phone: secretary?['mobile'] as String?,
        icon: Icons.apartment_outlined,
        color: const Color(0xFF1565C0),
      ),
      if (_guards.isEmpty)
        _contactCard(
          title: 'Security Guard',
          name: 'No additional guard registered',
          phone: null,
          icon: Icons.security,
          color: const Color(0xFF008A65),
        )
      else
        for (var index = 0; index < _guards.length; index++)
          _contactCard(
            title: index == 0 ? 'Security Guard' : 'Additional Security Guard',
            name: '${_guards[index]['name'] ?? 'Security Guard'}',
            phone: _guards[index]['mobile'] as String?,
            icon: Icons.security,
            color: const Color(0xFF008A65),
          ),
      _contactCard(
        title: 'Electrician',
        name: '',
        phone: '9876543210',
        icon: Icons.electrical_services_outlined,
        color: const Color(0xFFF57C00),
      ),
      _contactCard(
        title: 'Plumber',
        name: '',
        phone: '8765432109',
        icon: Icons.plumbing_outlined,
        color: const Color(0xFF1976D2),
      ),
      _contactCard(
        title: 'Carpenter',
        name: '',
        phone: '7654321098',
        icon: Icons.handyman_outlined,
        color: const Color(0xFF795548),
      ),
      _contactCard(
        title: 'Police Emergency',
        name: 'Police',
        phone: '100',
        icon: Icons.local_police_outlined,
        color: const Color(0xFF1565C0),
      ),
      _contactCard(
        title: 'Ambulance',
        name: 'Emergency medical service',
        phone: '108',
        icon: Icons.medical_services_outlined,
        color: const Color(0xFFD32F2F),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final contacts = _contactCards();
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Emergency Contacts'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh contacts',
            onPressed: _isLoading ? null : _loadContacts,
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
                      onPressed: _loadContacts,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: contacts.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) => contacts[index],
            ),
    );
  }
}
