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
  String selectedOrgan = "None";
  String role = "user"; // default role

  File? _imageFile;
  bool loading = false;

  // Cloudinary setup
  final cloudinary = CloudinaryPublic(
    'dsbl8r7fq',
    'flutter_upload',
    cache: false,
  );

  final List<String> bloodGroups = [
    "A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"
  ];

  final List<String> organTypes = [
    "None", "Kidney", "Heart", "Liver", "Lungs", "Eyes (Cornea)", "All Organs"
  ];

  // Replace with your Main Admin UID
  final String mainAdminUID = "MAIN_ADMIN_UID";

  @override
  void initState() {
    super.initState();
    loadUserData();
  }

  Future<void> loadUserData() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    //  Check if Main Admin
    if (user.uid == mainAdminUID) {
      role = "admin";
    } else {
      //   Check donors collection
      DocumentSnapshot donorDoc =
      await FirebaseFirestore.instance.collection("donors").doc(user.uid).get();
      if (donorDoc.exists) {
        role = "donor";
      } else {
        //   Check admins collection
        DocumentSnapshot adminDoc =
        await FirebaseFirestore.instance.collection("admins").doc(user.uid).get();
        if (adminDoc.exists) {
          role = "admin";
        } else {
          // Default to users collection
          role = "user";
        }
      }
    }

    //   Load data from the correct collection
    String collectionName = getCollectionName(role);
    DocumentSnapshot doc =
    await FirebaseFirestore.instance.collection(collectionName).doc(user.uid).get();

    if (!doc.exists) return;

    final data = doc.data() as Map<String, dynamic>;
    setState(() {
      nameCtrl.text = data['name'] ?? '';
      emailCtrl.text = data['email'] ?? '';
      phoneCtrl.text = data['phone'] ?? '';
      locationCtrl.text = data['location'] ?? '';

      if (role == "donor") {
        ageCtrl.text = data['age'] ?? '';
        weightCtrl.text = data['weight'] ?? '';
        medicalCtrl.text = data['medical_status'] ?? '';
        lastDonateCtrl.text = data['last_donation'] ?? '';
        selectedBlood = data['blood_group'] ?? 'A+';
        selectedOrgan = data['organ_donor'] ?? 'None';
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
    if (picked != null) {
      setState(() => _imageFile = File(picked.path));
    }
  }

  Future<String?> uploadImage(String uid) async {
    if (_imageFile == null) return null;

    try {
      CloudinaryResponse res = await cloudinary.uploadFile(
        CloudinaryFile.fromFile(
          _imageFile!.path,
          folder: 'profile_photos',
          publicId: uid,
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

    String? photoUrl = await uploadImage(user.uid);
    String collectionName = getCollectionName(role);

    Map<String, dynamic> updateData = {
      "name": nameCtrl.text.trim(),
      "email": emailCtrl.text.trim(),
      "phone": phoneCtrl.text.trim(),
      "location": locationCtrl.text.trim(),

    };

    if (role == "donor") {
      updateData.addAll({
        "age": ageCtrl.text.trim(),
        "weight": weightCtrl.text.trim(),
        "medical_status": medicalCtrl.text.trim(),
        "last_donation": lastDonateCtrl.text.trim(),
        "blood_group": selectedBlood,
        "organ_donor": selectedOrgan,
      });
    }

    if (photoUrl != null) updateData["photo"] = photoUrl;

    await FirebaseFirestore.instance
        .collection(collectionName)
        .doc(user.uid)
        .update(updateData);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Profile Updated Successfully")),
    );

    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(role == "admin" ? "Admin Profile" : "Profile"),
        backgroundColor: Colors.redAccent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.grey.shade300,
                    child: _imageFile != null
                        ? ClipOval(
                      child: Image.file(
                        _imageFile!,
                        width: 120,
                        height: 120,
                        fit: BoxFit.cover,
                      ),
                    )
                        : const Icon(Icons.person,
                        size: 80, color: Colors.black54),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: IconButton(
                      icon: const Icon(Icons.camera_alt, color: Colors.black87),
                      onPressed: pickImage,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              buildTextField(nameCtrl, "Full Name"),
              buildTextField(emailCtrl, "Email"),
              buildTextField(phoneCtrl, "Phone"),
              buildTextField(locationCtrl, "Location"),
              if (role == "donor") ...[
                buildTextField(ageCtrl, "Age"),
                buildTextField(weightCtrl, "Weight (KG)"),
                buildTextField(medicalCtrl, "Medical Status"),
              ],
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: loading ? null : updateProfile,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: Colors.redAccent,
                ),
                child: loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Update Profile"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildTextField(TextEditingController ctrl, String label,
      {bool readOnly = false, VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: ctrl,
        readOnly: readOnly,
        onTap: onTap,
        validator: (value) =>
        value == null || value.isEmpty ? 'Field required' : null,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
