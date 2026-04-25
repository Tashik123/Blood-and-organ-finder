import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloudinary_public/cloudinary_public.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final _formKey = GlobalKey<FormState>();

  TextEditingController nameCtrl = TextEditingController();
  TextEditingController emailCtrl = TextEditingController();
  TextEditingController phoneCtrl = TextEditingController();
  TextEditingController locationCtrl = TextEditingController();
  TextEditingController ageCtrl = TextEditingController();
  TextEditingController weightCtrl = TextEditingController();
  TextEditingController medicalCtrl = TextEditingController();
  TextEditingController lastDonateCtrl = TextEditingController();

  String selectedBlood = "A+";
  String? selectedOrgan;
  String role = "user";

  File? _imageFile;
  String? photoUrl;
  bool loading = false;

  final cloudinary = CloudinaryPublic('dsbl8r7fq', 'flutter_upload', cache: false);

  final List<String> bloodGroups = ["A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"];

  @override
  void initState() {
    super.initState();
    loadUserData();
  }

  Future<void> loadUserData() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    DocumentSnapshot donorDoc = await FirebaseFirestore.instance.collection("donors").doc(user.uid).get();
    if (donorDoc.exists) {
      role = "donor";
      loadDataFromDoc(donorDoc);
      return;
    }

    DocumentSnapshot mainAdminDoc = await FirebaseFirestore.instance.collection("admins").doc("MAIN_ADMIN").get();
    if (mainAdminDoc.exists && mainAdminDoc['uid'] == user.uid) {
      role = "admin";
      loadDataFromDoc(mainAdminDoc);
      return;
    }

    DocumentSnapshot userDoc = await FirebaseFirestore.instance.collection("users").doc(user.uid).get();
    if (userDoc.exists) {
      role = "user";
      loadDataFromDoc(userDoc);
    }
  }

  void loadDataFromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    setState(() {
      nameCtrl.text = data['name'] ?? '';
      emailCtrl.text = data['email'] ?? '';
      phoneCtrl.text = data['phone'] ?? '';
      locationCtrl.text = data['location'] ?? '';
      photoUrl = data['photo'] ?? '';

      if (role == "donor") {
        ageCtrl.text = data['age'] ?? '';
        weightCtrl.text = data['weight'] ?? '';
        medicalCtrl.text = data['medical_status'] ?? '';
        selectedBlood = data['blood_group'] ?? 'A+';
        selectedOrgan = data['organ_donor'];

        if (data['last_donation'] != null) {
          final lastDonationTimestamp = data['last_donation'];
          if (lastDonationTimestamp is Timestamp) {
            final dt = lastDonationTimestamp.toDate();
            lastDonateCtrl.text = "${dt.day}-${dt.month}-${dt.year}";
          } else if (lastDonationTimestamp is String) {
            lastDonateCtrl.text = lastDonationTimestamp;
          }
        } else {
          lastDonateCtrl.text = '';
        }
      }
    });
  }

  String getCollectionName(String role) {
    if (role == "donor") return "donors";
    if (role == "admin") return "admins";
    return "users";
  }

  Future<void> pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => _imageFile = File(picked.path));
  }

  Future<String?> uploadImage(String uid) async {
    if (_imageFile == null) return photoUrl;

    try {
      CloudinaryResponse res = await cloudinary.uploadFile(
        CloudinaryFile.fromFile(
          _imageFile!.path,
          folder: "profile_photos",
          publicId: "${uid}_${DateTime.now().millisecondsSinceEpoch}",
        ),
      );
      return res.secureUrl;
    } catch (e) {
      print("Cloudinary Upload Error: $e");
      return null;
    }
  }

  Future<void> updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => loading = true);
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    String? uploadedPhoto = await uploadImage(user.uid);
    String collectionName = getCollectionName(role);

    Map<String, dynamic> data = {
      "name": nameCtrl.text.trim(),
      "email": emailCtrl.text.trim(),
      "phone": phoneCtrl.text.trim(),
      "location": locationCtrl.text.trim(),
    };

    if (role == "donor") {
      data.addAll({
        "age": ageCtrl.text.trim(),
        "weight": weightCtrl.text.trim(),
        "medical_status": medicalCtrl.text.trim(),
        "last_donation": lastDonateCtrl.text.trim(),
        "blood_group": selectedBlood,
        "organ_donor": selectedOrgan ?? "",
      });
    }

    if (uploadedPhoto != null) data["photo"] = uploadedPhoto;

    await FirebaseFirestore.instance.collection(collectionName).doc(user.uid).update(data);

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Profile Updated Successfully")));
    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[200],
      appBar: AppBar(
        title: const Text("Profile"),
        backgroundColor: Colors.redAccent,
        elevation: 8,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // 3D Avatar
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: Colors.grey.shade500,
                        offset: const Offset(5, 5),
                        blurRadius: 10,
                        spreadRadius: 1),
                    const BoxShadow(
                        color: Colors.white,
                        offset: Offset(-5, -5),
                        blurRadius: 10,
                        spreadRadius: 1),
                  ],
                ),
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundColor: Colors.grey.shade300,
                      backgroundImage: _imageFile != null
                          ? FileImage(_imageFile!)
                          : (photoUrl != null ? NetworkImage(photoUrl!) as ImageProvider : null),
                      child: (_imageFile == null && (photoUrl == null || photoUrl!.isEmpty))
                          ? const Icon(Icons.person, size: 80, color: Colors.black54)
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                                color: Colors.grey.shade500,
                                offset: const Offset(2, 2),
                                blurRadius: 5),
                          ],
                        ),
                        child: IconButton(
                            icon: const Icon(Icons.camera_alt, color: Colors.redAccent),
                            onPressed: pickImage),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 3D TextFields
              build3DTextField(nameCtrl, "Full Name"),
              build3DTextField(emailCtrl, "Email"),
              build3DTextField(phoneCtrl, "Phone"),
              build3DTextField(locationCtrl, "Location"),

              if (role == "donor") ...[
                build3DTextField(ageCtrl, "Age"),
                build3DTextField(weightCtrl, "Weight (KG)"),
                build3DTextField(medicalCtrl, "Medical Status"),
                build3DTextField(lastDonateCtrl, "Last Donation", readOnly: true),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: selectedBlood,
                  decoration: InputDecoration(
                    labelText: "Blood Group",
                    filled: true,
                    fillColor: Colors.grey.shade200,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                  items: bloodGroups.map((bg) => DropdownMenuItem(value: bg, child: Text(bg))).toList(),
                  onChanged: (val) => setState(() => selectedBlood = val!),
                ),
                const SizedBox(height: 10),

                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('organs').snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const CircularProgressIndicator();

                    final organsList = snapshot.data!.docs.map((doc) => doc['name'].toString()).toList();

                    if (selectedOrgan != null && !organsList.contains(selectedOrgan)) {
                      selectedOrgan = null;
                    }

                    return DropdownButtonFormField<String>(
                      value: selectedOrgan,
                      decoration: InputDecoration(
                        labelText: "Organ Donor (Optional)",
                        filled: true,
                        fillColor: Colors.grey.shade200,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                      hint: const Text("Select Organ"),
                      items: organsList.map((o) => DropdownMenuItem(value: o, child: Text(o))).toList(),
                      onChanged: (val) => setState(() => selectedOrgan = val),
                    );
                  },
                ),
              ],

              const SizedBox(height: 20),

              // 3D Button
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.redAccent.shade100,
                        offset: const Offset(5, 5),
                        blurRadius: 15,
                        spreadRadius: 1),
                    const BoxShadow(
                        color: Colors.white,
                        offset: Offset(-5, -5),
                        blurRadius: 15,
                        spreadRadius: 1),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: loading ? null : updateProfile,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 55),
                    backgroundColor: Colors.redAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Update Profile", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget build3DTextField(TextEditingController ctrl, String label, {bool readOnly = false, VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Colors.grey.shade500,
                offset: const Offset(4, 4),
                blurRadius: 5,
                spreadRadius: 1),
            const BoxShadow(
                color: Colors.white,
                offset: Offset(-4, -4),
                blurRadius: 5,
                spreadRadius: 1),
          ],
        ),
        child: TextFormField(
          controller: ctrl,
          readOnly: readOnly,
          onTap: onTap,
          validator: (value) => value == null || value.isEmpty ? "Field required" : null,
          decoration: InputDecoration(
            labelText: label,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          ),
        ),
      ),
    );
  }
}
