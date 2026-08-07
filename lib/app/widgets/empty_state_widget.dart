import 'package:flutter/material.dart';

class EmptyStateWidget extends StatelessWidget {
  final String message;

  const EmptyStateWidget({
    super.key,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment:
            MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.inbox,
            size: 70,
            color: Colors.grey,
          ),
          const SizedBox(height: 10),
          Text(message),
        ],
      ),
    );
  }
}