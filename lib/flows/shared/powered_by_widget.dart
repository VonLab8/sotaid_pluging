import 'package:flutter/material.dart';

/// Reusable widget for "Powered by SotaBoost" text
class PoweredBySotaBoost extends StatelessWidget {
  const PoweredBySotaBoost({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      'Powered by SotaBoost',
      style: TextStyle(
        fontSize: 14,
        color: Colors.grey.shade500,
      ),
    );
  }
}
