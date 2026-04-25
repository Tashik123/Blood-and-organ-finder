import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';
import 'package:bcrypt/bcrypt.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/services.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  TextEditingController nameCtrl = TextEditingController();
  TextEditingController emailCtrl = TextEditingController();
  TextEditingController passCtrl = TextEditingController();
  TextEditingController phoneCtrl = TextEditingController();
  TextEditingController locationCtrl = TextEditingController();
  TextEditingController ageCtrl = TextEditingController();
  TextEditingController weightCtrl = TextEditingController();
  TextEditingController medicalCtrl = TextEditingController();
  TextEditingController lastDonateCtrl = TextEditingController();

  String? selectedBlood;
  String? selectedOrgan;
  String selectedRole = "user";

  bool loading = false;

  double? latitude;
  double? longitude;
  bool isAvailable = true;

  final List<String> bloodGroups = ["A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"];
  final List<String> roles = ["user", "donor", "admin"];

  String hashPassword(String password) {
    return BCrypt.hashpw(password, BCrypt.gensalt());
  }

  Future<void> getCurrentLocation() async {
    LocationPermission permission = await Geolocator.requestPermission();

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Location permission denied")),
      );
      return;
    }

    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    setState(() {
      latitude = position.latitude;
      longitude = position.longitude;
      locationCtrl.text = "Location detected";
    });
  }

  Future<void> registerUser() async {
    if (!_formKey.currentState!.validate()) return;

    if (selectedRole == "donor" && (latitude == null || longitude == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please detect location first")),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final firestore = FirebaseFirestore.instance;

      UserCredential userCredential =
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailCtrl.text.trim(),
        password: passCtrl.text.trim(),
      );

      String uid = userCredential.user!.uid;

      if (selectedRole == "admin") {
        final adminDocRef = firestore.collection('admins').doc('MAIN_ADMIN');
        final adminExists = await adminDocRef.get();

        if (adminExists.exists) {
          await userCredential.user!.delete();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Admin already exists")),
          );
          setState(() => loading = false);
          return;
        }
      }

      String collectionName = "users";
      String docId = uid;

      if (selectedRole == "donor") collectionName = "donors";
      if (selectedRole == "admin") {
        collectionName = "admins";
        docId = "MAIN_ADMIN";
      }

      Map<String, dynamic> data = {
        "uid": uid,
        "name": nameCtrl.text.trim(),
        "email": emailCtrl.text.trim(),
        "phone": phoneCtrl.text.trim(),
        "location": locationCtrl.text.trim(),
        "latitude": latitude,
        "longitude": longitude,
        "role": selectedRole,
        "created_at": DateTime.now(),
        "photo": "",
        "password": hashPassword(passCtrl.text.trim()),
      };

      if (selectedRole == "donor") {
        Timestamp? lastDonationTimestamp;
        if (lastDonateCtrl.text.isNotEmpty) {
          final parts = lastDonateCtrl.text.split('-');
          lastDonationTimestamp = Timestamp.fromDate(DateTime(
            int.parse(parts[2]),
            int.parse(parts[1]),
            int.parse(parts[0]),
          ));
        }

        data.addAll({
          "age": ageCtrl.text.trim(),
          "weight": weightCtrl.text.trim(),
          "medical_status": medicalCtrl.text.trim(),
          "last_donation": lastDonationTimestamp,
          "blood_group": selectedBlood,     // required
          "organ_donor": selectedOrgan,     // optional
          "isAvailable": isAvailable,
          "status": "pending",
        });
      }

      if (selectedRole == "user") {
        data.addAll({
          "status": "pending",
        });
      }

      await firestore.collection(collectionName).doc(docId).set(data);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Account Created Successfully")),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }

    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Register"), backgroundColor: Colors.blue),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              buildTextField(nameCtrl, "Full Name", icon: Icons.person),
              buildTextField(emailCtrl, "Email", icon: Icons.email),
              buildTextField(passCtrl, "Password", obscure: true, icon: Icons.lock),

              // PHONE NUMBER FIELD (FIXED)
              buildTextField(
                phoneCtrl,
                "Phone",
                icon: Icons.call,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly, //Only digits allowed
                  LengthLimitingTextInputFormatter(11),   //  Max 11 digits
                ],
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Field required';
                  if (value.length != 11) return 'Enter valid 11-digit phone number';
                  return null;
                },
              ),

              buildTextField(
                locationCtrl,
                "City / Location (Tap to detect)",
                icon: Icons.location_on,
                readOnly: false,
                onTap: getCurrentLocation,
              ),

              const SizedBox(height: 15),

              DropdownButtonFormField<String>(
                value: selectedRole,
                decoration: InputDecoration(
                  labelText: "Select Role",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: roles
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (val) => setState(() => selectedRole = val!),
              ),

              const SizedBox(height: 15),

              if (selectedRole == "donor") ...[
                buildTextField(ageCtrl, "Age", icon: Icons.cake),
                buildTextField(weightCtrl, "Weight (KG)", icon: Icons.monitor_weight),
                buildTextField(medicalCtrl, "Medical Status", icon: Icons.medical_services),
                buildTextField(
                  lastDonateCtrl,
                  "Last Donation Date",
                  readOnly: true,
                  icon: Icons.calendar_today,
                  onTap: () async {
                    DateTime? pickDate = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(1900),
                      lastDate: DateTime.now(),
                    );
                    if (pickDate != null) {
                      lastDonateCtrl.text =
                      "${pickDate.day}-${pickDate.month}-${pickDate.year}";
                    }
                  },
                ),
                const SizedBox(height: 10),

                // Blood Group
                DropdownButtonFormField<String>(
                  value: selectedBlood,
                  decoration: InputDecoration(
                    labelText: "Blood Group *",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  hint: const Text("Select Blood Group"),
                  items: bloodGroups
                      .map((bg) => DropdownMenuItem(value: bg, child: Text(bg)))
                      .toList(),
                  onChanged: (val) => setState(() => selectedBlood = val),
                  validator: (value) =>
                  value == null || value.isEmpty
                      ? "Please select blood group"
                      : null,
                ),

                const SizedBox(height: 10),

                // Organ (Optional)
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('organs').snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const CircularProgressIndicator();
                    }

                    final organsList = snapshot.data!.docs
                        .map((doc) => doc['name'].toString())
                        .toList();

                    return DropdownButtonFormField<String>(
                      value: selectedOrgan,
                      decoration: InputDecoration(
                        labelText: "Organ Donor (Optional)",
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      hint: const Text("Select Organ (Optional)"),
                      items: organsList
                          .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                          .toList(),
                      onChanged: (val) => setState(() => selectedOrgan = val),
                    );
                  },
                ),
              ],

              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: loading ? null : registerUser,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: Colors.blue,
                ),
                child: loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Register"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildTextField(
      TextEditingController ctrl,
      String label, {
        bool obscure = false,
        bool readOnly = false,
        VoidCallback? onTap,
        IconData? icon,
        List<TextInputFormatter>? inputFormatters, //  added for phone
        String? Function(String?)? validator,      //  added custom validator
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: ctrl,
        obscureText: obscure,
        readOnly: readOnly,
        onTap: onTap,
        inputFormatters: inputFormatters,  //
        validator: validator ?? (value) => value == null || value.isEmpty ? 'Field required' : null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: icon != null ? Icon(icon) : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
