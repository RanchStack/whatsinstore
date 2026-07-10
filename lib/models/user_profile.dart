class UserProfile {
  final String id;
  final String userId;
  final String email;
  final String? username;

  UserProfile({
    required this.id,
    required this.userId,
    required this.email,
    this.username,
  });

  Map<String, dynamic> toMap() {
    return {'id': id, 'userId': userId, 'email': email, 'username': username};
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'],
      userId: map['userId'],
      email: map['email'],
      username: map['username'],
    );
  }
}
