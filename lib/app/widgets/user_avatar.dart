import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/user_model.dart';

class UserAvatar extends StatelessWidget {
  final UserModel user;
  final double radius;
  final Color backgroundColor;
  final Color foregroundColor;

  const UserAvatar({
    super.key,
    required this.user,
    this.radius = 20,
    this.backgroundColor = const Color(0xFFE8F1FF),
    this.foregroundColor = const Color(0xFF1565C0),
  });

  @override
  Widget build(BuildContext context) {
    final imagePath = user.profileImagePath;
    final isAsset = imagePath?.startsWith('assets/') ?? false;
    final fallback = Icon(
      user.role == 'Admin'
          ? Icons.admin_panel_settings
          : user.role == 'Resident'
          ? Icons.person
          : Icons.security,
      size: radius,
      color: foregroundColor,
    );

    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      child: imagePath == null || imagePath.isEmpty
          ? fallback
          : ClipOval(
              child: SizedBox(
                width: radius * 2,
                height: radius * 2,
                child: isAsset
                    ? Image.asset(
                        imagePath,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => fallback,
                      )
                    : Image.file(
                        File(imagePath),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => fallback,
                      ),
              ),
            ),
    );
  }
}
