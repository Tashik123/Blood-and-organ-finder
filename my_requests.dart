import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MyRequests extends StatefulWidget {
  const MyRequests({super.key});

  @override
  State<MyRequests> createState() => _MyRequestsState();
}

class _MyRequestsState extends State<MyRequests> {
  final String donorId = FirebaseAuth.instance.currentUser!.uid;

  DateTime? lastDonationDate;

  @override
  void initState() {
    super.initState();
    loadDonorData();
  }

  Future<void> loadDonorData() async {
    final donorDoc =
    await FirebaseFirestore.instance.collection('donors').doc(donorId).get();
    if (donorDoc.exists) {
      final data = donorDoc.data();
      if (data != null && data['last_donation'] != null) {
        Timestamp ts = data['last_donation'];
        setState(() {
          lastDonationDate = ts.toDate();
        });
      }
    }
  }

  bool canDonate() {
    if (lastDonationDate == null) return true;
    final now = DateTime.now();
    final diff = now.difference(lastDonationDate!).inDays;
    return diff >= 90;
  }

  Future<void> acceptRequest(String docId) async {
    await FirebaseFirestore.instance
        .collection('emergency_requests')
        .doc(docId)
        .update({
      'status': 'accepted',
      'acceptedBy': donorId,
      'acceptedAt': Timestamp.now(),
    });
  }

  Future<void> rejectRequest(String docId) async {
    await FirebaseFirestore.instance
        .collection('emergency_requests')
        .doc(docId)
        .update({
      'rejectedBy': FieldValue.arrayUnion([donorId])
    });
  }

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
        title: const Text('My Requests'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('emergency_requests')
            .where('targetDonors', arrayContains: donorId)
            .orderBy('time', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text('No emergency requests for you at the moment'),
            );
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final data = doc.data() as Map<String, dynamic>;

              if ((data['rejectedBy'] ?? []).contains(donorId)) {
                return const SizedBox.shrink();
              }

              final String status = data['status'] ?? 'active';
              final String? acceptedBy = data['acceptedBy'];

              LatLng? location;
              if (data['latitude'] != null && data['longitude'] != null) {
                location = LatLng(data['latitude'], data['longitude']);
              }

              final bool allowAccept = canDonate();

              return Card(
                color: status == 'accepted' && acceptedBy == donorId
                    ? Colors.red.shade50
                    : Colors.white,
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              data['name'] != null && data['name'].toString().isNotEmpty
                                  ? data['name']
                                  : 'Unknown',
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ),
                          if (status == 'accepted' && acceptedBy == donorId)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'ACCEPTED',
                                style: TextStyle(color: Colors.white, fontSize: 12),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 6),
                      Text('Blood Group: ${data['blood_group'] ?? ''}'),
                      Text('Organ: ${data['organ_donor'] ?? ''}'),

                      const SizedBox(height: 8),
                      if (location != null)
                        SizedBox(
                          height: 200,
                          width: double.infinity,
                          child: GoogleMap(
                            initialCameraPosition: CameraPosition(
                              target: location,
                              zoom: 15,
                            ),
                            markers: {
                              Marker(
                                markerId: MarkerId(doc.id),
                                position: location,
                                infoWindow: InfoWindow(
                                  title: data['name'],
                                  snippet:
                                  'Blood: ${data['blood_group']}, Organ: ${data['organ_donor']}',
                                ),
                              ),
                            },
                            zoomControlsEnabled: true,
                          ),
                        ),

                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => makePhoneCall(data['phone']),
                              child: Text(
                                'Phone: ${data['phone'] ?? ''}',
                                style: const TextStyle(
                                  color: Colors.blue,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.call, color: Colors.green),
                            onPressed: () => makePhoneCall(data['phone']),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          ElevatedButton(
                            onPressed: status == 'active' && allowAccept
                                ? () => acceptRequest(doc.id)
                                : null,
                            style: ElevatedButton.styleFrom(
                                backgroundColor: status == 'active' && allowAccept
                                    ? Colors.green
                                    : Colors.grey),
                            child: status == 'active' && allowAccept
                                ? const Text('Accept')
                                : const Text('Cannot Donate (3 months)'),
                          ),
                          if (status == 'active')
                            ElevatedButton(
                              onPressed: () => rejectRequest(doc.id),
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.grey),
                              child: const Text('Reject'),
                            ),
                        ],
                      ),

                      const SizedBox(height: 8),
                      if (status == 'accepted' && acceptedBy == donorId)
                        const Text(
                          'You have accepted this emergency request',
                          style: TextStyle(color: Colors.red),
                        ),
                      if (status == 'accepted' && acceptedBy != donorId)
                        const Text(
                          'This request has already been accepted by another donor',
                          style: TextStyle(
                            color: Colors.orange,
                            fontWeight: FontWeight.bold,
                          ),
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
