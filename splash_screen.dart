import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../screens/login_screen.dart';
import '../admin/admin_dashboard.dart';
import '../Home view/home_view.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key}); // const constructor FIXED

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    checkLogin();
  }

  Future<void> checkLogin() async {
    await Future.delayed(const Duration(seconds: 2)); // splash delay
    if (!mounted) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    } else {
      final role = await getUserRole(user);
      if (!mounted) return;

      if (role == 'admin') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdminDashboard()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeView()),
        );
      }
    }
  }

  Future<String> getUserRole(User user) async {
    final adminDoc = await FirebaseFirestore.instance
        .collection('admins')
        .doc('MAIN_ADMIN')
        .get();

    if (adminDoc.exists && adminDoc.data()?['uid'] == user.uid) {
      return 'admin';
    }

    final donorDoc = await FirebaseFirestore.instance
        .collection('donors')
        .doc(user.uid)
        .get();
    if (donorDoc.exists) return 'donor';

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    if (userDoc.exists) return 'user';

    return 'unknown';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: Image.asset(
          'assets/images/splash.jpeg',
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
