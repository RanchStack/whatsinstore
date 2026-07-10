import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:whats_in_store_app/controllers/auth_controller.dart';
import 'package:whats_in_store_app/models/user_profile.dart';

class UserProvider extends ChangeNotifier {
  final UserProfileController _controller = UserProfileController.instance;

  UserProfile? _userProfile;

  UserProfile? get userProfile => _userProfile;
  String? get username => _userProfile?.username;

  // for testing purposes
  String? get userId => _userProfile?.userId;
  String? get email => _userProfile?.email;

  Future<void> setProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    UserProfile? profile = await _controller.fetchUserProfile();

    profile ??= await _controller.createUserProfile();

    _userProfile = profile;

    notifyListeners();
  }

  Future<void> updateDisplayName(String newName) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final updatedProfile = await _controller.updateUsername(newName);

    _userProfile = updatedProfile;

    notifyListeners();
  }

  void setUserProfile(UserProfile userProfile) async {
    _userProfile = UserProfile(
      id: userProfile.id,
      userId: userProfile.userId,
      email: userProfile.email,
      username: userProfile.username,
    );

    notifyListeners();
  }

  void clearUser() {
    _userProfile = null;

    notifyListeners();
  }
}
