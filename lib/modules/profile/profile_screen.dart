import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../../app/widgets/user_avatar.dart';
import '../../models/user_model.dart';
import '../../services/admin_data_service.dart';
import '../../services/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  final UserModel user;

  const ProfileScreen({super.key, required this.user});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();
  final _adminDataService = AdminDataService();
  final _imagePicker = ImagePicker();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _mobileController;
  late final TextEditingController _societyController;
  late final TextEditingController _secretaryIdController;
  late final TextEditingController _flatController;
  late final TextEditingController _wingController;
  late final TextEditingController _memberCountController;
  late final TextEditingController _employeeIdController;
  String? _newImagePath;
  bool _removeImage = false;
  bool _isSaving = false;

  String? get _imagePath =>
      _removeImage ? null : (_newImagePath ?? widget.user.profileImagePath);

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    _nameController = TextEditingController(text: user.name);
    _emailController = TextEditingController(text: user.email);
    _mobileController = TextEditingController(text: user.mobile);
    _societyController = TextEditingController(text: user.societyName ?? '');
    _secretaryIdController = TextEditingController(
      text: user.secretaryId ?? '',
    );
    _flatController = TextEditingController(text: user.flatNo ?? '');
    _wingController = TextEditingController(text: user.wing ?? '');
    _memberCountController = TextEditingController(text: '${user.memberCount}');
    _employeeIdController = TextEditingController(text: user.employeeId ?? '');
  }

  Future<void> _pickImage() async {
    try {
      final selected = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (selected == null) return;

      final supportDirectory = await getApplicationSupportDirectory();
      final imageDirectory = Directory(
        path.join(supportDirectory.path, 'profile_images'),
      );
      await imageDirectory.create(recursive: true);
      final extension = path.extension(selected.path).toLowerCase();
      final imageName =
          'profile_${widget.user.id}_${DateTime.now().microsecondsSinceEpoch}'
          '${extension.isEmpty ? '.jpg' : extension}';
      final imageBytes = await selected.readAsBytes();
      if (imageBytes.isEmpty) {
        throw StateError('The selected image is empty.');
      }
      final savedFile = await File(
        path.join(imageDirectory.path, imageName),
      ).writeAsBytes(imageBytes, flush: true);
      if (!mounted) return;
      setState(() {
        _newImagePath = savedFile.path;
        _removeImage = false;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not select profile photo: $error')),
      );
    }
  }

  Future<void> _viewProfileImage() async {
    final imagePath = _imagePath;
    if (imagePath == null || imagePath.isEmpty) return;

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _ProfileImageViewer(imagePath: imagePath),
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    final user = widget.user;
    final updatedUser = UserModel(
      id: user.id,
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      mobile: _mobileController.text.trim(),
      password: user.password,
      role: user.role,
      societyName: user.role == 'Admin'
          ? _societyController.text.trim()
          : user.societyName,
      secretaryId: user.role == 'Admin'
          ? _secretaryIdController.text.trim()
          : user.secretaryId,
      flatNo: user.role == 'Resident'
          ? _flatController.text.trim()
          : user.flatNo,
      wing: user.role == 'Resident' ? _wingController.text.trim() : user.wing,
      memberCount: user.role == 'Resident'
          ? int.parse(_memberCountController.text.trim())
          : user.memberCount,
      employeeId: user.role == 'Security Guard'
          ? _employeeIdController.text.trim()
          : user.employeeId,
      profileImagePath: _imagePath,
    );

    try {
      await _authService.updateProfile(updatedUser);
      String? notificationWarning;
      if (user.role == 'Resident' || user.role == 'Security Guard') {
        try {
          final societyName = user.societyName?.trim().isNotEmpty == true
              ? user.societyName!.trim()
              : 'Society';
          await _adminDataService.recordActivity(
            societyName: societyName,
            title: '${user.role} profile updated',
            message: '${updatedUser.name} · ${updatedUser.email}',
          );
        } catch (error) {
          notificationWarning =
              'Profile saved, but admin notification could not be saved: $error';
        }
      }
      user
        ..name = updatedUser.name
        ..email = updatedUser.email
        ..mobile = updatedUser.mobile
        ..societyName = updatedUser.societyName
        ..secretaryId = updatedUser.secretaryId
        ..flatNo = updatedUser.flatNo
        ..wing = updatedUser.wing
        ..memberCount = updatedUser.memberCount
        ..employeeId = updatedUser.employeeId
        ..profileImagePath = updatedUser.profileImagePath;
      if (!mounted) return;
      if (notificationWarning != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(notificationWarning)));
      }
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not save profile: $error')));
    }
  }

  Widget _field({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        textCapitalization: keyboardType == TextInputType.emailAddress
            ? TextCapitalization.none
            : TextCapitalization.words,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        validator: validator,
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _societyController.dispose();
    _secretaryIdController.dispose();
    _flatController.dispose();
    _wingController.dispose();
    _memberCountController.dispose();
    _employeeIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: Column(
                  children: [
                    Semantics(
                      button: true,
                      label: _imagePath == null
                          ? 'No profile photo selected'
                          : 'View profile photo',
                      child: InkWell(
                        onTap: _isSaving || _imagePath == null
                            ? null
                            : _viewProfileImage,
                        customBorder: const CircleBorder(),
                        child: Stack(
                          children: [
                            UserAvatar(
                              key: ValueKey(_imagePath),
                              user: UserModel(
                                id: user.id,
                                name: user.name,
                                email: user.email,
                                mobile: user.mobile,
                                password: user.password,
                                role: user.role,
                                profileImagePath: _imagePath,
                              ),
                              radius: 58,
                            ),
                            if (_imagePath != null)
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.surface,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Padding(
                                    padding: EdgeInsets.all(5),
                                    child: Icon(
                                      Icons.zoom_in,
                                      size: 17,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _isSaving ? null : _pickImage,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Choose profile photo'),
                    ),
                    if (_imagePath != null)
                      TextButton.icon(
                        onPressed: _isSaving
                            ? null
                            : () => setState(() {
                                _newImagePath = null;
                                _removeImage = true;
                              }),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Remove photo'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _field(
                label: 'Full name',
                icon: Icons.person_outline,
                controller: _nameController,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Name is required'
                    : null,
              ),
              _field(
                label: 'Email',
                icon: Icons.email_outlined,
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Email is required';
                  }
                  if (!RegExp(
                    r'^[\w.-]+@([\w-]+\.)+[\w-]{2,}$',
                  ).hasMatch(value.trim())) {
                    return 'Enter a valid email';
                  }
                  return null;
                },
              ),
              _field(
                label: 'Mobile number',
                icon: Icons.phone_outlined,
                controller: _mobileController,
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Mobile number is required';
                  }
                  if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(value.trim())) {
                    return 'Enter a valid mobile number';
                  }
                  return null;
                },
              ),
              if (user.role == 'Admin') ...[
                _field(
                  label: 'Society name',
                  icon: Icons.apartment_outlined,
                  controller: _societyController,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Society name is required'
                      : null,
                ),
                _field(
                  label: 'Secretary ID',
                  icon: Icons.badge_outlined,
                  controller: _secretaryIdController,
                ),
              ],
              if (user.role == 'Resident') ...[
                _field(
                  label: 'Flat number',
                  icon: Icons.home_outlined,
                  controller: _flatController,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Flat number is required'
                      : null,
                ),
                _field(
                  label: 'Wing',
                  icon: Icons.apartment_outlined,
                  controller: _wingController,
                ),
                _field(
                  label: 'Total number of members',
                  icon: Icons.people_outline,
                  controller: _memberCountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) {
                    final memberCount = int.tryParse(value?.trim() ?? '');
                    if (memberCount == null || memberCount < 1) {
                      return 'Enter at least 1 member';
                    }
                    return null;
                  },
                ),
              ],
              if (user.role == 'Security Guard')
                _field(
                  label: 'Employee ID',
                  icon: Icons.badge_outlined,
                  controller: _employeeIdController,
                ),
              const SizedBox(height: 8),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _isSaving ? null : _saveProfile,
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save Profile'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileImageViewer extends StatelessWidget {
  final String imagePath;

  const _ProfileImageViewer({required this.imagePath});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Profile photo'),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4,
          child: Image.file(
            File(imagePath),
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Could not load this profile photo.',
                style: TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
