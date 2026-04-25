import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Timestamp support

class DonorProfilePage extends StatelessWidget {
  final Map<String, dynamic> donor;
  const DonorProfilePage({super.key, required this.donor});

  // ---------------- Phone Call Function ----------------
  Future<void> makePhoneCall(String phone) async {
    final Uri url = Uri.parse("tel:$phone");
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      throw 'Could not launch $phone';
    }
  }

  @override
  Widget build(BuildContext context) {
    final photoUrl = donor['photo'] as String?;
    return Scaffold(
      appBar: AppBar(
        title: Text(donor['name'] ?? "Donor Detail"),
        backgroundColor: Colors.redAccent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ---------------- Profile Photo ----------------
            Center(
              child: CircleAvatar(
                radius: 60,
                backgroundColor: Colors.grey[300],
                backgroundImage: (photoUrl != null && photoUrl.isNotEmpty)
                    ? NetworkImage(photoUrl)
                    : null,
                child: (photoUrl == null || photoUrl.isEmpty)
                    ? const Icon(Icons.person, size: 60, color: Colors.white)
                    : null,
              ),
            ),
            const SizedBox(height: 20),

            // ---------------- Details Cards ----------------
            detailCard("Name", donor['name']),
            detailCard("Phone", donor['phone'], isCall: true),
            detailCard("Blood Group", donor['blood_group']),
            detailCard("Organ Donor", donor['organ_donor']),
            detailCard("Location", donor['location']),
            detailCard("Age", donor['age']?.toString()),
            detailCard("Weight", donor['weight'] != null ? "${donor['weight']} kg" : null),
            detailCard("Medical Status", donor['medical_status']),

            detailCard(
              "Last Donation",
              donor['last_donation'] != null
                  ? formatTimestamp(donor['last_donation']) // ✅ convert Timestamp to String
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- Detail Card Widget ----------------
  Widget detailCard(String title, String? value, {bool isCall = false}) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 3,
      child: ListTile(
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(value, style: const TextStyle(fontSize: 16)),
        trailing: isCall
            ? IconButton(
          icon: const Icon(Icons.call, color: Colors.green),
          onPressed: () => makePhoneCall(value),
        )
            : null,
      ),
    );
  }

  // ---------------- Helper Function ----------------
  // Converts Firestore Timestamp to readable String
  String formatTimestamp(dynamic timestamp) {
    if (timestamp is String) return timestamp; // already string
    if (timestamp is Timestamp) {
      final dt = timestamp.toDate();
      return "${dt.day}/${dt.month}/${dt.year}"; // dd/mm/yyyy
    }
    return '';
  }
}
