import 'package:flutter/material.dart';
import 'users_section.dart';
import 'donors_section.dart';
import 'emergency_requests_section.dart';
import 'availability_logs_section.dart';

class DashboardScreen extends StatelessWidget {
  DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Admin Dashboard")),
      body: SingleChildScrollView(
        child: Column(
          children: [
            UsersSection(),
            DonorsSection(),
            EmergencyRequestsSection(),
            AvailabilityLogsSection(),
          ],
        ),
      ),
    );
  }
}
