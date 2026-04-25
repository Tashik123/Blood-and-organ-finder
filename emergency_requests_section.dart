import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../screens/emergency/map_picker_page.dart';
import 'package:flutter/services.dart';


class EmergencyRequestsSection extends StatefulWidget {
  const EmergencyRequestsSection({super.key});

  @override
  State<EmergencyRequestsSection> createState() =>
      _EmergencyRequestsSectionState();
}

class _EmergencyRequestsSectionState extends State<EmergencyRequestsSection> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController locationController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();

  String? selectedBloodGroup;
  String? selectedOrgan;

  double? pickedLat;
  double? pickedLng;

  final List<String> bloodGroups = [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'
  ];

  Future<void> submitEmergencyRequest() async {
    if (pickedLat == null || pickedLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please pick location from map")),
      );
      return;
    }

    if (selectedBloodGroup == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select blood group")),
      );
      return;
    }

    String userId = FirebaseAuth.instance.currentUser!.uid;

    //  Find matching donors from 'donors' collection
    Query donorQuery = FirebaseFirestore.instance
        .collection("donors")
        .where("blood_group", isEqualTo: selectedBloodGroup);

    // Organ optional
    if (selectedOrgan != null && selectedOrgan!.isNotEmpty) {
      donorQuery = donorQuery.where("organ_donor", isEqualTo: selectedOrgan);
    }

    QuerySnapshot donorSnapshot = await donorQuery.get();

    List<String> donorIds = donorSnapshot.docs
        .map((doc) => doc['uid'] as String)
        .toList();

    //   Add request to Firestore
    await FirebaseFirestore.instance.collection("emergency_requests").add({
      "name": nameController.text.trim(),
      "blood_group": selectedBloodGroup,
      "organ_donor": selectedOrgan ?? "", //
      "location_text": locationController.text.trim(),
      "latitude": pickedLat,
      "longitude": pickedLng,
      "phone": phoneController.text.trim(),
      "time": Timestamp.now(),
      "userId": userId,
      "status": "active",
      "targetDonors": donorIds,
      "acceptedBy": null,
      "rejectedBy": [],
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Emergency request submitted successfully!")),
    );

    // Clear all fields
    nameController.clear();
    locationController.clear();
    phoneController.clear();
    setState(() {
      selectedBloodGroup = null;
      selectedOrgan = null;
      pickedLat = null;
      pickedLng = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.red,
        title: const Text('Emergency Request'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),

                // Name Field
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: "Name",
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                  value!.isEmpty ? "Enter your name" : null,
                ),
                const SizedBox(height: 15),

                // Blood Group Dropdown
                DropdownButtonFormField<String>(
                  value: selectedBloodGroup,
                  items: bloodGroups
                      .map((bg) => DropdownMenuItem(
                    value: bg,
                    child: Text(bg),
                  ))
                      .toList(),
                  decoration: const InputDecoration(
                    labelText: "Select Blood Group",
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    setState(() {
                      selectedBloodGroup = value;
                    });
                  },
                  validator: (value) =>
                  value == null ? "Select blood group" : null,
                ),
                const SizedBox(height: 15),

                // Organ Dropdown (Optional)
                StreamBuilder<QuerySnapshot>(
                  stream:
                  FirebaseFirestore.instance.collection('organs').snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const CircularProgressIndicator();
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Text(
                        "No organs available",
                        style: TextStyle(color: Colors.red),
                      );
                    }

                    final organsList = snapshot.data!.docs
                        .map((doc) => doc['name'].toString())
                        .toSet()
                        .toList();
                    if (selectedOrgan != null && !organsList.contains(selectedOrgan)) {
                      selectedOrgan = null;
                    }

                    return DropdownButtonFormField<String>(
                      value: selectedOrgan,
                      items: organsList
                          .map((org) => DropdownMenuItem<String>(
                        value: org,
                        child: Text(org),
                      ))
                          .toList(),
                      decoration: const InputDecoration(
                        labelText: "Select Organ (Optional)",
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) {
                        setState(() {
                          selectedOrgan = value;
                        });
                      },
                      // validator removed because optional
                    );
                  },
                ),
                const SizedBox(height: 15),

                // Location Picker
                TextFormField(
                  controller: locationController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: "Pick Location from Map",
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.map),
                  ),
                  onTap: () async {
                    final LatLng? result = await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const MapPickerPage()),
                    );

                    if (result != null) {
                      setState(() {
                        pickedLat = result.latitude;
                        pickedLng = result.longitude;
                        locationController.text =
                        "Lat: ${result.latitude.toStringAsFixed(5)}, "
                            "Lng: ${result.longitude.toStringAsFixed(5)}";
                      });
                    }
                  },
                  validator: (_) =>
                  pickedLat == null ? "Please pick location from map" : null,
                ),
                const SizedBox(height: 15),

                // Phone
              TextFormField(
                controller: phoneController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 11,
                validator: (value) =>
                value == null || value.length != 11 ? "Enter valid 11-digit phone number" : null,
                decoration: InputDecoration(
                  labelText: "Phone",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),

                const SizedBox(height: 25),

                // Submit Button
                Center(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 40, vertical: 14),
                    ),
                    child: const Text(
                      "Submit Request",
                      style: TextStyle(fontSize: 18, color: Colors.white),
                    ),
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        submitEmergencyRequest();
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
