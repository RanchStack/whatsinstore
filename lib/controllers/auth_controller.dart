import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whats_in_store_app/models/user_profile.dart';
import 'package:whats_in_store_app/pages/home_page.dart';
import 'package:whats_in_store_app/pages/sign_in_page.dart';

SupabaseClient get supabase => Supabase.instance.client;

/// Shows the sign-in page until there's a session, then the home page.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, _) {
        final user = supabase.auth.currentUser;
        if (user == null) return const SignInPage();
        // Keyed by user so switching accounts rebuilds the home page from scratch.
        return HomePage(key: ValueKey(user.id));
      },
    );
  }
}

class UserProfileController {
  static const UserProfileController instance = UserProfileController._();
  static const tableName = 'profiles';

  const UserProfileController._();

  User get _user {
    final user = supabase.auth.currentUser;
    if (user == null) throw StateError('Not signed in');
    return user;
  }

  /// The signed-in user's profile. The database creates it at sign-up.
  Future<UserProfile> fetchUserProfile() async {
    final user = _user;
    final row =
        await supabase.from(tableName).select().eq('id', user.id).single();
    return UserProfile.fromMap(row, email: user.email);
  }

  Future<UserProfile> updateUsername(String username) async {
    final user = _user;
    final row =
        await supabase
            .from(tableName)
            .update({'username': username})
            .eq('id', user.id)
            .select()
            .single();
    return UserProfile.fromMap(row, email: user.email);
  }

  Future<void> signIn(String email, String password) async {
    await supabase.auth.signInWithPassword(email: email, password: password);
  }

  /// Returns true when the account is ready, false when the user must confirm their email first.
  Future<bool> signUp({
    required String email,
    required String password,
    String? displayName,
    bool wantsOwner = false,
  }) async {
    final response = await supabase.auth.signUp(
      email: email,
      password: password,
      data: {
        if (displayName != null && displayName.isNotEmpty)
          'display_name': displayName,
        'wants_owner': wantsOwner,
      },
    );
    return response.session != null;
  }

  Future<void> signOut() => supabase.auth.signOut();
}

/// Usernames: 3–30 letters, numbers, underscores or dots (matches the database check).
String? validateUsername(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Enter a username';
  if (!RegExp(r'^[A-Za-z0-9_.]{3,30}$').hasMatch(v)) {
    return '3–30 letters, numbers, _ or .';
  }
  return null;
}
