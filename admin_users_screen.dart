import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminUsersScreen extends StatelessWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Users Management"),
          backgroundColor: Colors.red,
          bottom: const TabBar(
            tabs: [
              Tab(text: "Pending"),
              Tab(text: "Approved"),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            UsersList(statusFilter: "pending"),
            UsersList(statusFilter: "approved"),
          ],
        ),
      ),
    );
  }
}

class UsersList extends StatelessWidget {
  final String statusFilter;
  const UsersList({super.key, required this.statusFilter});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text("Error: ${snapshot.error}"));
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final users = snapshot.data!.docs.where((user) {
          final data = user.data() as Map<String, dynamic>;
          final status = data.containsKey('status') ? data['status'] : "pending";
          return status.toString().toLowerCase() == statusFilter.toLowerCase();
        }).toList();

        if (users.isEmpty) {
          return Center(
            child: Text(
              statusFilter == "pending" ? "No pending users" : "No approved users",
              style: const TextStyle(fontSize: 16),
            ),
          );
        }

        return ListView.builder(
          itemCount: users.length,
          itemBuilder: (context, index) {
            var user = users[index];
            final data = user.data() as Map<String, dynamic>;

            final name = data['name'] ?? "No Name";
            final email = data['email'] ?? "No Email";
            final phone = data['phone'] ?? "N/A";
            final status = data.containsKey('status') ? data['status'] : "pending";
            final photoUrl = data['photoUrl'] ?? ""; // optional photo field

            return Card(
              margin: const EdgeInsets.all(10),
              child: ListTile(
                leading: photoUrl.isNotEmpty
                    ? CircleAvatar(
                  backgroundImage: NetworkImage(photoUrl),
                )
                    : const CircleAvatar(
                  backgroundColor: Colors.redAccent,
                  child: Icon(Icons.person, color: Colors.white),
                ),
                title: Text(name),
                subtitle: Text("Email: $email\nPhone: $phone"),
                isThreeLine: true,
                trailing: statusFilter == "pending"
                    ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.check, color: Colors.green),
                      onPressed: () async {
                        await FirebaseFirestore.instance
                            .collection('users')
                            .doc(user.id)
                            .update({'status': 'approved'});
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.red),
                      onPressed: () async {
                        await FirebaseFirestore.instance
                            .collection('users')
                            .doc(user.id)
                            .update({'status': 'rejected'});
                      },
                    ),
                  ],
                )
                    : null,
              ),
            );
          },
        );
      },
    );
  }
}
