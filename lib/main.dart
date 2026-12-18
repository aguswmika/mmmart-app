import 'package:flutter/material.dart';

import 'app/theme.dart';

void main() {
  runApp(const MMMartApp());
}

class MMMartApp extends StatelessWidget {
  const MMMartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MMMart',
      theme: appTheme,
      home: const Scaffold(
        backgroundColor: AppColors.ink,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'MMMart',
                style: TextStyle(
                  color: AppColors.lime,
                  fontSize: 44,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text('Supervisor Tenant', style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}
