import 'package:donor_finder/Dashboard/donor_profile_page.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminDonorsScreen extends StatelessWidget {
  const AdminDonorsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Donors Management"),
          backgroundColor: Colors.red,
          bottom: const TabBar(
            tabs: [
              Tab(text: "Pending"),
              Tab(text: "Approved"),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            DonorsList(statusFilter: "pending"),
            DonorsList(statusFilter: "approved"),
          ],
        ),
      ),
    );
  }
}

class DonorsList extends StatelessWidget {
  final String statusFilter;
  const DonorsList({super.key, required this.statusFilter});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('donors').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text("Error: ${snapshot.error}"));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final donors = snapshot.data!.docs.where((donor) {
          final data = donor.data() as Map<String, dynamic>;
          final status = data.containsKey('status') ? data['status'] : "pending";
          return status.toString().toLowerCase() == statusFilter.toLowerCase();
        }).toList();

        if (donors.isEmpty) {
          return Center(
            child: Text(
              statusFilter == "pending"
                  ? "No pending donors"
                  : "No approved donors",
              style: const TextStyle(fontSize: 16),
            ),
          );
        }

        return ListView.builder(
          itemCount: donors.length,
          itemBuilder: (context, index) {
            var donor = donors[index];
            final data = donor.data() as Map<String, dynamic>;

            final name = data['name'] ?? "No Name";
            final blood = data['blood_group'] ?? "N/A";
            final organ = data['organ_donor'] ?? "N/A";
            final status = data.containsKey('status') ? data['status'] : "pending";
            final photoUrl = data['photoUrl'] ?? ""; // optional field

            return Card(
              margin: const EdgeInsets.all(10),
              child: ListTile(
                leading: photoUrl.isNotEmpty
                    ? CircleAvatar(
                  backgroundImage: NetworkImage(photoUrl),
                )
                    : const CircleAvatar(
                  backgroundColor: Colors.redAccent,
                  child: Icon(Icons.person, color: Colors.white),
                ),
                title: Text(name),
                subtitle: Text("Blood: $blood | Organ: $organ"),
                isThreeLine: true,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => DonorProfilePage(donor: donor.data() as Map<String, dynamic>),
                    ),
                  );
                },

                trailing: statusFilter == "pending"
                    ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.check, color: Colors.green),
                      onPressed: () async {
                        await FirebaseFirestore.instance
                            .collection('donors')
                            .doc(donor.id)
                            .update({'status': 'approved'});
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.red),
                      onPressed: () async {
                        await FirebaseFirestore.instance
                            .collection('donors')
                            .doc(donor.id)
                            .update({'status': 'rejected'});
                      },
                    ),
                  ],
                )
                    : null,
              ),
            );
          },
        );
      },
    );
  }
}
