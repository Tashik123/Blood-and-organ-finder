import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

class MySentRequests extends StatefulWidget {
  const MySentRequests({super.key});

  @override
  State<MySentRequests> createState() => _MySentRequestsState();
}

class _MySentRequestsState extends State<MySentRequests> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

  // Call function
  Future<void> makePhoneCall(String phoneNumber) async {
    final Uri uri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not launch phone call')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.red,
        title: const Text('My Notifications'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('emergency_requests')
            .where('userId', isEqualTo: currentUserId)
            .orderBy('time', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No requests submitted yet.'));
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final status = data['status'] ?? 'active';
              final acceptedBy = data['acceptedBy'];

              return Card(
                color: status == 'accepted' ? Colors.red.shade50 : Colors.white,
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Request for ${data['organ_donor'] ?? 'unknown'}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text('Blood Group: ${data['blood_group'] ?? ''}'),
                      Text('Location: ${data['location'] ?? ''}'),
                      const SizedBox(height: 6),

                      // Status and donor info
                      if (status == 'active')
                        const Text(
                          'Status: Pending...',
                          style: TextStyle(color: Colors.orange),
                        ),
                      if (status == 'accepted' && acceptedBy != null)
                        FutureBuilder<DocumentSnapshot>(
                          future: FirebaseFirestore.instance
                              .collection('donors')
                              .doc(acceptedBy)
                              .get(),
                          builder: (context, donorSnapshot) {
                            if (!donorSnapshot.hasData) {
                              return const Text('Loading donor info...');
                            }
                            final donorData =
                            donorSnapshot.data!.data() as Map<String, dynamic>;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Status: Accepted by ${donorData['name']}',
                                  style: const TextStyle(color: Colors.green),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () =>
                                            makePhoneCall(donorData['phone']),
                                        child: Text(
                                          'Phone: ${donorData['phone']}',
                                          style: const TextStyle(
                                            color: Colors.blue,
                                            decoration:
                                            TextDecoration.underline,
                                          ),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.call,
                                          color: Colors.green),
                                      onPressed: () =>
                                          makePhoneCall(donorData['phone']),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
