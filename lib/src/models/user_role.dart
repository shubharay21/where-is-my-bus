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
    required this.phone,
    required this.role,
    this.assignedBusId,
    this.assignedBusNumber,
  });

  final String name;
  final String phone;
  final UserRole role;
  final String? assignedBusId;
  final String? assignedBusNumber;
}
