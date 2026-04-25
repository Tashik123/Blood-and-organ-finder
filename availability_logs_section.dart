import 'package:donor_finder/Dashboard/donor_profile_page.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AvailabilityLogsSection extends StatelessWidget {
  const AvailabilityLogsSection({super.key});

  DateTime parseDateSafe(dynamic value) {
    if (value == null) return DateTime.now();

    if (value is Timestamp) {
      return value.toDate();
    } else if (value is String) {
      try {
        final parts = value.split('-'); // expecting "dd-mm-yyyy"
        if (parts.length != 3) return DateTime.now();
        return DateTime(
          int.parse(parts[2]),
          int.parse(parts[1]),
          int.parse(parts[0]),
        );
      } catch (_) {
        return DateTime.now();
      }
    } else if (value is DateTime) {
      return value;
    }

    return DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final eligibleDate = now.subtract(const Duration(days: 90)); // 90 days rule

    return Scaffold(
      backgroundColor: Colors.grey[200],
      appBar: AppBar(
        backgroundColor: Colors.redAccent,
        elevation: 8,
        title: const Text('Available Donors'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('donors').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final availableDocs = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final isAvailable = data['isAvailable'] == true;
            final lastDonationDate = parseDateSafe(data['last_donation']);
            final registrationDate = parseDateSafe(data['created_at']);
            final referenceDate = lastDonationDate.isAfter(DateTime(0))
                ? lastDonationDate
                : registrationDate;
            return isAvailable && referenceDate.isBefore(eligibleDate);
          }).toList();

          if (availableDocs.isEmpty) {
            return const Center(child: Text('No available donors at the moment'));
          }

          return ListView.builder(
            itemCount: availableDocs.length,
            itemBuilder: (context, index) {
              final data = availableDocs[index].data() as Map<String, dynamic>;
              final lastDate = parseDateSafe(data['last_donation']);
              final registrationDate = parseDateSafe(data['created_at']);
              final displayDate = lastDate.isAfter(DateTime(0)) ? lastDate : registrationDate;
              final photoUrl = data['photo'] as String?;

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.grey.shade500,
                        offset: const Offset(4, 4),
                        blurRadius: 8),
                    const BoxShadow(
                        color: Colors.white,
                        offset: Offset(-4, -4),
                        blurRadius: 8),
                  ],
                ),
                child: ListTile(
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  leading: CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.red[100],
                    backgroundImage: (photoUrl != null && photoUrl.isNotEmpty)
                        ? NetworkImage(photoUrl)
                        : null,
                    child: (photoUrl == null || photoUrl.isEmpty)
                        ? const Icon(Icons.person, color: Colors.red)
                        : null,
                  ),
                  title: Text(
                    data['name'] ?? 'Donor',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Blood Group: ${data['blood_group'] ?? 'N/A'}'),
                      Text(
                        'Last Donation: ${displayDate.day}-${displayDate.month}-${displayDate.year}',
                      ),
                    ],
                  ),
                  trailing: const Icon(Icons.check_circle, color: Colors.green),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DonorProfilePage(donor: data),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
