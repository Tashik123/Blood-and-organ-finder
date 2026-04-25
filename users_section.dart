import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
class UsersSection extends StatelessWidget {
   const UsersSection({super.key});

   @override
   Widget build(BuildContext context) {
     return Scaffold(
       appBar: AppBar(
         backgroundColor: Colors.red,
         title: Text('Users Section'),
       ),
     );
   }
 }