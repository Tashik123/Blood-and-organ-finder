import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:donor_finder/screens/forgot.dart';
import 'package:donor_finder/screens/register_screen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../Home View/home_view.dart';
import '../admin/admin_dashboard.dart'; // Admin Dashboard

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();

  bool loading = false;
  bool googleLoading = false;


  // Email/Password Login

  Future<void> loginUser() async {
    setState(() => loading = true);

    try {
      //  Sign in
      UserCredential userCredential =
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailCtrl.text.trim(),
        password: passCtrl.text.trim(),
      );

      final uid = userCredential.user!.uid;
      final firestore = FirebaseFirestore.instance;

      //  Check if admin
      final adminDoc = await firestore.collection('admins').doc('MAIN_ADMIN').get();
      if (adminDoc.exists && adminDoc['uid'] == uid) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdminDashboard()),
        );
      } else {
        //  Check status for normal users / donors
        DocumentSnapshot? userDoc = await firestore.collection('users').doc(uid).get();
        DocumentSnapshot? donorDoc = await firestore.collection('donors').doc(uid).get();

        String? status;
        String role = "user";

        if (userDoc.exists) {
          status = userDoc['status'];
          role = userDoc['role'];
        } else if (donorDoc.exists) {
          status = donorDoc['status'];
          role = donorDoc['role'];
        }

        // If not approved → sign out & show message
        if (status != "approved") {
          await FirebaseAuth.instance.signOut();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Your account is not approved by admin yet."),
              backgroundColor: Colors.red,
            ),
          );
          setState(() => loading = false);
          return;
        }

        // Approved → navigate to HomeView
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeView()),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }

    setState(() => loading = false);
  }
  // GOOGLE LOGIN
  Future<void> signInWithGoogle() async {
    setState(() => googleLoading = true);

    try {
      final GoogleSignIn googleSignIn = GoogleSignIn();

      // Safe disconnect
      try {
        await googleSignIn.signOut();
        await googleSignIn.disconnect();
      } catch (_) {}

      final GoogleSignInAccount? gUser = await googleSignIn.signIn();
      if (gUser == null) {
        setState(() => googleLoading = false);
        return;
      }

      final GoogleSignInAuthentication gAuth = await gUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: gAuth.accessToken,
        idToken: gAuth.idToken,
      );

      UserCredential userCredential =
      await FirebaseAuth.instance.signInWithCredential(credential);

      final uid = userCredential.user!.uid;
      final firestore = FirebaseFirestore.instance;

      // Check admin
      final adminDoc = await firestore.collection('admins').doc('MAIN_ADMIN').get();
      if (adminDoc.exists && adminDoc['uid'] == uid) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdminDashboard()),
        );
      } else {
        // Check status for normal users/donors
        DocumentSnapshot? userDoc = await firestore.collection('users').doc(uid).get();
        DocumentSnapshot? donorDoc = await firestore.collection('donors').doc(uid).get();

        String? status;

        if (userDoc.exists) {
          status = userDoc['status'];
        } else if (donorDoc.exists) {
          status = donorDoc['status'];
        }

        if (status != "approved") {
          await FirebaseAuth.instance.signOut();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Your account is not approved by admin yet."),
              backgroundColor: Colors.red,
            ),
          );
          setState(() => googleLoading = false);
          return;
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeView()),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }

    setState(() => googleLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue.shade50,
      body: Center(
        child: Container(
          padding: const EdgeInsets.all(22),
          margin: const EdgeInsets.symmetric(horizontal: 25),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                blurRadius: 15,
                offset: Offset(0, 8),
                color: Colors.black12,
              )
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Login",
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),

              TextField(
                controller: emailCtrl,
                decoration: InputDecoration(
                  labelText: "Email",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 15),

              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: "Password",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: loading ? null : loginUser,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: Colors.blue,
                ),
                child: loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Login", style: TextStyle(fontSize: 18)),
              ),

              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ForgotPassword()),
                  );
                },
                child: const Text("Forgot Password"),
              ),
              const SizedBox(height: 10),

              ElevatedButton.icon(
                onPressed: googleLoading ? null : signInWithGoogle,
                icon: googleLoading
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const FaIcon(FontAwesomeIcons.google, color: Colors.red),
                label: const Text(
                  "Sign in with Google",
                  style: TextStyle(fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  side: const BorderSide(color: Colors.black12),
                ),
              ),

              const SizedBox(height: 10),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RegisterPage()),
                  );
                },
                child: const Text("Create an Account"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
