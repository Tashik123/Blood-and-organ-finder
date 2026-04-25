import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:donor_finder/Dashboard/availability_logs_section.dart';
import 'package:donor_finder/screens/filtering/searching.dart';
import 'package:donor_finder/screens/nearby_donor.dart';
import 'package:donor_finder/screens/profile/my_requests.dart';
import 'package:donor_finder/screens/profile/my_sent_requests.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../Home View/home_view.dart';
import '../screens/login_screen.dart';
import '../screens/profile/profile_view.dart';

class CustomDrawer extends StatefulWidget {
  const CustomDrawer({super.key});

  Future<Map<String, dynamic>?> getUserData() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      DocumentSnapshot donorDoc = await FirebaseFirestore.instance
          .collection("donors")
          .doc(user.uid)
          .get();
      if (donorDoc.exists) {
        var data = donorDoc.data() as Map<String, dynamic>;
        data["role"] = "donor";
        return data;
      }

      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .get();
      if (userDoc.exists) {
        var data = userDoc.data() as Map<String, dynamic>;
        data["role"] = "user";
        return data;
      }

      DocumentSnapshot adminDoc = await FirebaseFirestore.instance
          .collection("admins")
          .doc(user.uid)
          .get();
      if (adminDoc.exists) {
        var data = adminDoc.data() as Map<String, dynamic>;
        data["role"] = "admin";
        return data;
      }
    }
    return null;
  }

  @override
  State<CustomDrawer> createState() => _CustomDrawerState();
}

class _CustomDrawerState extends State<CustomDrawer> {

  /// 🔹 3D Drawer Tile
  Widget drawerTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color iconColor = Colors.red,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Material(
        elevation: 6,
        shadowColor: Colors.black26,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          tileColor: Colors.white,
          leading: Icon(icon, color: iconColor),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          onTap: onTap,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SingleChildScrollView(
        child: Column(
          children: [

            /// ===== Drawer Header (UNCHANGED) =====
            FutureBuilder<Map<String, dynamic>?>(
              future: widget.getUserData(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(
                    height: 200,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (!snapshot.hasData || snapshot.data == null) {
                  return const SizedBox(
                    height: 200,
                    child: UserAccountsDrawerHeader(
                      accountName: Text("Guest User"),
                      accountEmail: Text("guest@example.com"),
                      currentAccountPicture: CircleAvatar(
                        child: Icon(Icons.person,
                            size: 50, color: Colors.white),
                        backgroundColor: Colors.grey,
                      ),
                      decoration: BoxDecoration(color: Colors.red),
                    ),
                  );
                }

                String name = snapshot.data!['name'] ?? "User";
                String email = snapshot.data!['email'] ?? "email@example.com";
                String? img = snapshot.data!['photo'];

                return SizedBox(
                  height: 200,
                  child: UserAccountsDrawerHeader(
                    accountName: Text(name),
                    accountEmail: Text(email),
                    currentAccountPicture: CircleAvatar(
                      backgroundImage:
                      (img != null && img.isNotEmpty)
                          ? NetworkImage(img)
                          : null,
                      child: (img == null || img.isEmpty)
                          ? const Icon(Icons.person,
                          size: 50, color: Colors.white)
                          : null,
                      backgroundColor: Colors.grey,
                    ),
                    decoration: const BoxDecoration(color: Colors.red),
                  ),
                );
              },
            ),

            const SizedBox(height: 10),

            /// ===== Drawer Menu =====
            drawerTile(
              icon: Icons.home,
              title: "Home",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context, MaterialPageRoute(builder: (_) => HomeView()));
              },
            ),

            drawerTile(
              icon: Icons.person,
              title: "Profile",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context, MaterialPageRoute(builder: (_) => ProfileView()));
              },
            ),

            drawerTile(
              icon: Icons.list_alt,
              title: "My Requests",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context, MaterialPageRoute(builder: (_) => MyRequests()));
              },
            ),

            drawerTile(
              icon: Icons.notifications,
              title: "Notifications",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => MySentRequests()));
              },
            ),

            /// ✅ SETTINGS (RESTORED)
            drawerTile(
              icon: Icons.settings,
              title: "Settings",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context, MaterialPageRoute(builder: (_) => HomeView()));
              },
            ),

            drawerTile(
              icon: Icons.search,
              title: "Find Donors",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context, MaterialPageRoute(builder: (_) => Searching()));
              },
            ),

            drawerTile(
              icon: Icons.check_circle,
              title: "Availability Status",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => AvailabilityLogsSection()));
              },
            ),

            drawerTile(
              icon: Icons.location_on,
              title: "Nearby Donors",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => NearbyDonorPage()));
              },
            ),

            drawerTile(
              icon: Icons.logout,
              title: "Logout",
              iconColor: Colors.red,
              onTap: () async {
                Navigator.pop(context);
                await FirebaseAuth.instance.signOut();
                Navigator.pushReplacement(context,
                    MaterialPageRoute(builder: (_) => LoginPage()));
              },
            ),
          ],
        ),
      ),
    );
  }
}
