/// Role of the signed-in user.
enum UserRole {
  passenger('Passenger'),
  driver('Bus Driver');

  const UserRole(this.label);
  final String label;
}

/// Authenticated user profile (either Passenger or Bus Driver).
class AppUser {
  const AppUser({
    required this.name,
    required this.email,
    required this.role,
    this.assignedBusId,
  });

  final String name;
  final String email;
  final UserRole role;
  final String? assignedBusId;
}
