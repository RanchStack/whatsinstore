class UserProfile {
  final String id;
  final String? email;
  final String? username;
  final String? displayName;
  final bool wantsOwner;

  const UserProfile({
    required this.id,
    this.email,
    this.username,
    this.displayName,
    this.wantsOwner = false,
  });

  factory UserProfile.fromMap(Map<String, dynamic> map, {String? email}) {
    return UserProfile(
      id: map['id'] as String,
      email: email,
      username: map['username'] as String?,
      displayName: map['display_name'] as String?,
      wantsOwner: (map['wants_owner'] as bool?) ?? false,
    );
  }

  /// What to show for this person: username, else display name.
  String? get name => username ?? displayName;
}
