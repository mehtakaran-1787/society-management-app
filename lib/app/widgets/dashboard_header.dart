import 'package:flutter/material.dart';

class DashboardHeader extends StatelessWidget {

  final String societyName;
  final String secretaryName;

  const DashboardHeader({
    super.key,
    required this.societyName,
    required this.secretaryName,
  });

  @override
  Widget build(BuildContext context) {

    return Card(

      elevation: 3,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),

      child: Container(

        width: double.infinity,
        padding: const EdgeInsets.all(20),

        child: Column(

          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            Text(
              societyName,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 18),

            const Text(
              "Welcome,",
              style: TextStyle(
                fontSize: 18,
              ),
            ),

            const SizedBox(height: 5),

            Text(
              secretaryName,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              "Have a Nice Day!",
              style: TextStyle(
                color: Colors.grey,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}