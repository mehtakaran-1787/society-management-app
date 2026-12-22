import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../../models/user_model.dart';
import '../../services/admin_data_service.dart';

class ComplaintFormScreen extends StatefulWidget {
  final UserModel user;

  const ComplaintFormScreen({super.key, required this.user});

  @override
  State<ComplaintFormScreen> createState() => _ComplaintFormScreenState();
}

class _ComplaintFormScreenState extends State<ComplaintFormScreen> {
  static const _categories = [
    'Maintenance',
    'Security',
    'Cleanliness',
    'Noise',
    'Parking',
    'Plumbing',
    'Electrical',
    'Others',
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _imagePicker = ImagePicker();
  final _service = AdminDataService();

  String? _category;
  XFile? _image;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _selectImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image != null && mounted) {
        setState(() => _image = image);
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not select image: $error')));
    }
  }

  Future<String> _saveImagePermanently(XFile image) async {
    final documents = await getApplicationDocumentsDirectory();
    final imageDirectory = Directory(
      path.join(documents.path, 'complaint_images'),
    );
    await imageDirectory.create(recursive: true);
    final extension = path.extension(image.path);
    final destination = path.join(
      imageDirectory.path,
      'complaint_${DateTime.now().microsecondsSinceEpoch}$extension',
    );
    return (await File(image.path).copy(destination)).path;
  }

  Future<void> _submitComplaint() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    String? savedImagePath;
    try {
      final image = _image;
      if (image != null) {
        savedImagePath = await _saveImagePermanently(image);
      }
      await _service.submitComplaint(
        user: widget.user,
        title: _titleController.text,
        category: _category!,
        description: _descriptionController.text,
        imagePath: savedImagePath,
      );
      String? notificationWarning;
      try {
        final societyName = widget.user.societyName?.trim().isNotEmpty == true
            ? widget.user.societyName!.trim()
            : 'Society';
        await _service.recordActivity(
          societyName: societyName,
          title: 'New complaint',
          message:
              '${widget.user.name} · Flat ${widget.user.flatNo?.trim().isNotEmpty == true ? widget.user.flatNo!.trim() : 'N/A'} · '
              '${_titleController.text.trim()}',
        );
      } catch (error) {
        notificationWarning =
            'Complaint submitted, but admin notification could not be saved: $error';
      }
      if (!mounted) return;
      _titleController.clear();
      _descriptionController.clear();
      setState(() {
        _category = null;
        _image = null;
        _isSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            notificationWarning ?? 'Complaint submitted successfully.',
          ),
        ),
      );
    } catch (error) {
      if (savedImagePath != null) {
        final savedImage = File(savedImagePath);
        if (await savedImage.exists()) {
          await savedImage.delete();
        }
      }
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit complaint: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Raise Complaint')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Tell us what needs attention',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                'Your complaint will be sent to the society administration.',
                style: TextStyle(color: Colors.blueGrey.shade600),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Complaint title',
                  hintText: 'Please enter the complaint title',
                  prefixIcon: Icon(Icons.title),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a complaint title'
                    : null,
              ),
              const SizedBox(height: 18),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  prefixIcon: Icon(Icons.category_outlined),
                  border: OutlineInputBorder(),
                ),
                items: _categories
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _category = value),
                validator: (value) =>
                    value == null ? 'Select a category' : null,
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _descriptionController,
                textCapitalization: TextCapitalization.sentences,
                minLines: 5,
                maxLines: 8,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Provide details that can help resolve the issue',
                  alignLabelWithHint: true,
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 88),
                    child: Icon(Icons.description_outlined),
                  ),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a description'
                    : null,
              ),
              const SizedBox(height: 24),
              Text(
                'Attach an image (optional)',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              if (_image == null)
                OutlinedButton.icon(
                  onPressed: _isSubmitting ? null : _selectImage,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Upload image'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                )
              else
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    children: [
                      Image.file(
                        File(_image!.path),
                        width: double.infinity,
                        height: 220,
                        fit: BoxFit.cover,
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: IconButton.filledTonal(
                          tooltip: 'Remove image',
                          onPressed: _isSubmitting
                              ? null
                              : () => setState(() => _image = null),
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _isSubmitting ? null : _submitComplaint,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_outlined),
                label: Text(
                  _isSubmitting ? 'Submitting...' : 'Submit complaint',
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
