import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OrganDonorList extends StatefulWidget {
  const OrganDonorList({super.key});

  @override
  State<OrganDonorList> createState() => _OrganDonorListState();
}

class _OrganDonorListState extends State<OrganDonorList> {
  TextEditingController organCtrl = TextEditingController();
  bool loading = false;

  final organsCollection = FirebaseFirestore.instance.collection('organs');

  Future<void> addOrUpdateOrgan({String? docId}) async {
    final organName = organCtrl.text.trim();
    if (organName.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Please enter organ name")));
      return;
    }

    setState(() => loading = true);

    try {
      if (docId == null) {
        // check if organ already exists
        final snapshot =
        await organsCollection.where('name', isEqualTo: organName).get();
        if (snapshot.docs.isNotEmpty) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Organ already exists")));
        } else {
          await organsCollection.add({'name': organName});
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text("Organ added successfully")));
          organCtrl.clear();
        }
      } else {
        // update organ
        await organsCollection.doc(docId).update({'name': organName});
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("Organ updated successfully")));
        organCtrl.clear();
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    }

    setState(() => loading = false);
  }

  Future<void> deleteOrgan(String docId) async {
    try {
      await organsCollection.doc(docId).delete();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Organ deleted")));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  void showEditDialog(String docId, String currentName) {
    organCtrl.text = currentName;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Edit Organ"),
        content: TextField(
          controller: organCtrl,
          decoration: InputDecoration(
            labelText: "Organ Name",
            border:
            OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              organCtrl.clear();
              Navigator.pop(context);
            },
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              addOrUpdateOrgan(docId: docId);
              Navigator.pop(context);
            },
            child: const Text("Update"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Organ List"),
        backgroundColor: Colors.redAccent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: organCtrl,
                    decoration: InputDecoration(
                      labelText: "Organ Name",
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: loading ? null : () => addOrUpdateOrgan(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 18),
                  ),
                  child: loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Add"),
                )
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: organsCollection.snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final organs = snapshot.data?.docs ?? [];

                  if (organs.isEmpty) {
                    return const Center(child: Text("No organs added yet"));
                  }

                  return ListView.builder(
                    itemCount: organs.length,
                    itemBuilder: (context, index) {
                      final organ = organs[index];
                      final name = organ['name'] ?? '';

                      return Card(
                        child: ListTile(
                          title: Text(name),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.orange),
                                onPressed: () =>
                                    showEditDialog(organ.id, name),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => deleteOrgan(organ.id),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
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