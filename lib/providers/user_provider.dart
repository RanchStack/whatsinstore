import 'package:flutter/material.dart';
import 'package:whats_in_store_app/controllers/auth_controller.dart';
import 'package:whats_in_store_app/models/user_profile.dart';

class UserProvider extends ChangeNotifier {
  final UserProfileController _controller = UserProfileController.instance;

  UserProfile? _userProfile;

  UserProfile? get userProfile => _userProfile;
  String? get username => _userProfile?.name;
  String? get userId => _userProfile?.id;
  String? get email => _userProfile?.email;

  Future<void> setProfile() async {
    _userProfile = await _controller.fetchUserProfile();
    notifyListeners();
  }

  Future<void> updateUsername(String newName) async {
    _userProfile = await _controller.updateUsername(newName.trim());
    notifyListeners();
  }

  Future<void> signOut() async {
    await _controller.signOut();
    clearUser();
  }

  void clearUser() {
    _userProfile = null;
    notifyListeners();
  }
}
