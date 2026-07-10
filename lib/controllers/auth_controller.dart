import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide EmailAuthProvider;
import 'package:firebase_ui_auth/firebase_ui_auth.dart';
import 'package:flutter/material.dart';
import 'package:whats_in_store_app/models/user_profile.dart';
import 'package:whats_in_store_app/pages/home_page.dart';
import 'package:whats_in_store_app/services/db.dart';

// followed information found here :https://firebase.google.com/codelabs/firebase-auth-in-flutter-apps#0
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return SignInScreen(providers: [EmailAuthProvider()]);
        }
        return const HomePage();
      },
    );
  }
}

class UserProfileController {
  static FirebaseFirestore? _db;
  static const UserProfileController instance = UserProfileController._();
  static const tableName = 'user_profiles';

  const UserProfileController._();

  Future<FirebaseFirestore> get database async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Cannot update product when user is null');
    }

    if (_db != null) {
      return _db!;
    }

    _db = await getDatabase();
    return _db!;
  }

  Future<UserProfile?> fetchUserProfile() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Cannot fetch profile when user is null');
    }

    final db = await database;
    final snapshot =
        await db
            .collection('user_profiles')
            .where('userId', isEqualTo: user.uid)
            .get();

    if (snapshot.docs.isNotEmpty) {
      final data = snapshot.docs.first.data();

      return UserProfile.fromMap({...data, 'id': snapshot.docs.first.id});
    }

    return null;
  }

  Future<UserProfile> updateUsername(String username) async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Cannot update username when user is null');
    }

    final db = await database;

    final snapshot =
        await db
            .collection('/$tableName')
            .where('userId', isEqualTo: user.uid)
            .get();

    if (snapshot.docs.isEmpty) {
      throw StateError('No user profile found to update');
    }

    final docRef = snapshot.docs.first.reference;

    await docRef.update({'username': username});

    final docSnap = await docRef.get();

    final data = docSnap.data();
    if (data == null) {
      throw StateError('No data found in request snapshot');
    }

    var tempMap = {...data, 'id': docSnap.id};

    return UserProfile.fromMap(tempMap);
  }

  Future<UserProfile> createUserProfile() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Cannot create user profile when user is null');
    }

    final db = await database;

    final userProfile = {'userId': user.uid, 'email': user.email};

    final docRef = await db.collection('/$tableName').add(userProfile);
    final docSnap = await docRef.get();

    final data = docSnap.data();
    if (data == null) {
      throw StateError('No data found in user profile snapshot');
    }

    var tempMap = {...data, 'id': docSnap.id};

    return UserProfile.fromMap(tempMap);
  }
}
