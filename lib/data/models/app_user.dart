/// A PlanMates user profile (stored in `users/{uid}`).
class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.createdAt,
  });

  final String uid;
  final String name;
  final String email;
  final DateTime? createdAt;

  AppUser copyWith({String? name}) => AppUser(
    uid: uid,
    name: name ?? this.name,
    email: email,
    createdAt: createdAt,
  );
}
