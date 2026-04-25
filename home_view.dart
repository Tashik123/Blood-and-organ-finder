import 'package:donor_finder/Dashboard/availability_logs_section.dart';
import 'package:donor_finder/Dashboard/donors_section.dart';
import 'package:donor_finder/Dashboard/emergency_requests_section.dart';
import 'package:donor_finder/Dashboard/users_section.dart';
import 'package:donor_finder/screens/profile/my_sent_requests.dart';
import 'package:donor_finder/screens/profile/profile_view.dart';

import 'package:donor_finder/widget/custom_drawer.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../screens/filtering/searching.dart';
import '../screens/nearby_donor.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  int _currentIndex = 0;

  // Bottom navigation pages
  final List<Widget> _pages = [
    const HomeContent(),
    const ProfileView(),
    const Searching(),
    const NearbyDonorPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Colors.redAccent,
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: "Home",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: "Profile",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search),
            label: "Search",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.location_pin),
            label: "nearby",
          ),
        ],
      ),
    );
  }
}

//  Original Home content separated as a widget
class HomeContent extends StatelessWidget {
  const HomeContent({super.key});

  Future<Map<String, dynamic>?> getUserData() async {
    User? user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection("donors")
          .doc(user.uid)
          .get();

      if (doc.exists) {
        return doc.data() as Map<String, dynamic>;
      }
    }
    return null;
  }

  Future<void> addEmergencyRequest({
    required String name,
    required String bloodGroup,
    required String location,
    required String phone,
  }) async {
    await FirebaseFirestore.instance.collection("emergency_requests").add({
      "name": name,
      "bloodGroup": bloodGroup,
      "location": location,
      "phone": phone,
      "time": Timestamp.now(),
      "userId": FirebaseAuth.instance.currentUser!.uid,
    });
  }

  Future<void> addAvailabilityLog({
    required String status,
  }) async {
    await FirebaseFirestore.instance.collection("availability_logs").add({
      "userId": FirebaseAuth.instance.currentUser!.uid,
      "status": status,
      "date": Timestamp.now(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.redAccent,
        title: const Text(
          'Home',
          style: TextStyle(fontSize: 25),
        ),
        leading: Builder(
          builder: (context) => GestureDetector(
            onTap: () {
              Scaffold.of(context).openDrawer();
            },
            child: const Icon(Icons.menu),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_rounded),
            color: Colors.white,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => const MySentRequests()),
              );
            },
          ),
        ],
      ),
      drawer: CustomDrawer(),
      // floatingActionButton: Padding(
      //   padding: const EdgeInsets.only(bottom: 50.0, right: 16.0),
      //   child: FloatingActionButton(
      //      onPressed: () {
      //        ScaffoldMessenger.of(context).showSnackBar(
      //          const SnackBar(content: Text("Button Pressed")),
      //        );
      //      },
      //      child: const Icon(Icons.add, color: Colors.black),
      //    ),
      // ),
      // floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            Card(
              color: Colors.red[50],
              elevation: 5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(50),
              ),
              child: ListTile(
                leading: const Icon(Icons.bloodtype, color: Colors.red),
                title: const Text('Donors Section'),
                subtitle: const Text('Click to View Donors'),
                trailing: const Icon(Icons.arrow_forward, color: Colors.redAccent),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const DonorsSection()),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Card(
              color: Colors.red[50],
              elevation: 5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(50),
              ),
              child: ListTile(
                leading: const Icon(Icons.person_3, color: Colors.red),
                title: const Text('User Section'),
                subtitle: const Text('Click to View User'),
                trailing: const Icon(Icons.arrow_forward, color: Colors.red),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const UsersSection()),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            Card(
              color: Colors.red[50],
              elevation: 5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(50),
              ),
              child: ListTile(
                leading: const Icon(Icons.emergency_share, color: Colors.red),
                title: const Text('Emergency Request'),
                subtitle: const Text("Click to Request"),
                trailing: const Icon(Icons.arrow_forward, color: Colors.red),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const EmergencyRequestsSection()),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            Card(
              color: Colors.red[50],
              elevation: 5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(50),
              ),
              child: ListTile(
                leading: const Icon(Icons.circle, color: Colors.red),
                title: const Text('Availability Check'),
                subtitle: const Text('Click to Check'),
                trailing: const Icon(Icons.arrow_forward, color: Colors.red),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const AvailabilityLogsSection()),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Card(
              color: Colors.red[50],
              elevation: 5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(50),
              ),
              child: ListTile(
                leading: const Icon(Icons.location_pin, color: Colors.red),
                title: const Text('Near By Donors'),
                subtitle: const Text('Click to View Nearby'),
                trailing: const Icon(Icons.arrow_forward, color: Colors.red),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const NearbyDonorPage()),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
