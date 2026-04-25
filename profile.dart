import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloudinary_public/cloudinary_public.dart';

class AdminProfileView extends StatefulWidget {
  const AdminProfileView({super.key});

  @override
  State<AdminProfileView> createState() => _AdminProfileViewState();
}

class _AdminProfileViewState extends State<AdminProfileView> {
  final _formKey = GlobalKey<FormState>();

  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final locationCtrl = TextEditingController();

  File? _imageFile;
  bool loading = false;

  final cloudinary = CloudinaryPublic(
    'dsbl8r7fq',
    'flutter_upload',
    cache: false,
  );

  final String adminId = "MAIN_ADMIN";
  final String defaultAvatar =
      "https://res.cloudinary.com/demo/image/upload/v1696032047/default-avatar.png";

  @override
  void initState() {
    super.initState();
    loadAdminData();
  }

  // Load admin data from Firestore
  Future<void> loadAdminData() async {
    final doc = await FirebaseFirestore.instance
        .collection("admins")
        .doc(adminId)
        .get();

    if (!doc.exists) return;
    final data = doc.data()!;
    nameCtrl.text = data['name'] ?? '';
    emailCtrl.text = data['email'] ?? '';
    phoneCtrl.text = data['phone'] ?? '';
    locationCtrl.text = data['location'] ?? '';
  }

  // Pick image from gallery
  Future<void> pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => _imageFile = File(picked.path));
  }

  // Upload to Cloudinary
  Future<String?> uploadImage() async {
    if (_imageFile == null) return null;

    final uniqueId = DateTime.now().millisecondsSinceEpoch.toString();

    try {
      final res = await cloudinary.uploadFile(
        CloudinaryFile.fromFile(
          _imageFile!.path,
          folder: 'profile_photos',
          publicId: "MAIN_ADMIN_$uniqueId",
        ),
      );
      return res.secureUrl;
    } catch (e) {
      print("Cloudinary Upload Error: $e");
      return null;
    }
  }

  // Update profile in Firestore
  Future<void> updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      final photoUrl = await uploadImage();

      final updateData = {
        "name": nameCtrl.text.trim(),
        "email": emailCtrl.text.trim(),
        "phone": phoneCtrl.text.trim(),
        "location": locationCtrl.text.trim(),
        if (photoUrl != null) "photo": photoUrl,
      };

      await FirebaseFirestore.instance
          .collection("admins")
          .doc(adminId)
          .update(updateData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profile Updated Successfully")),
        );
      }
    } catch (e) {
      print("Update Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to update profile")),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ✅ Proper AppBar with back icon
      appBar: AppBar(
        title: const Text("Admin Profile"),
        backgroundColor: Colors.redAccent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection("admins")
            .doc(adminId)
            .snapshots(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data() as Map<String, dynamic>?;
          final photoUrl = data?['photo'] ?? defaultAvatar;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 60,
                        backgroundImage: _imageFile != null
                            ? FileImage(_imageFile!)
                            : NetworkImage(photoUrl) as ImageProvider,
                        key: ValueKey(photoUrl), // force rebuild when photo changes
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: IconButton(
                          icon: const Icon(Icons.camera_alt),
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
          );
        },
      ),
    );
  }

  Widget buildTextField(TextEditingController ctrl, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: ctrl,
        validator: (v) => v == null || v.isEmpty ? 'Field required' : null,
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
