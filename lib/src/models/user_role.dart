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

  Map<String, dynamic> toJson() => {
        'name': name,
        'phone': phone,
        'role': role.name,
        'assignedBusId': assignedBusId,
        'assignedBusNumber': assignedBusNumber,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final roleName = json['role'] as String? ?? 'passenger';
    final parsedRole = UserRole.values.firstWhere(
      (r) => r.name == roleName,
      orElse: () => UserRole.passenger,
    );
    return AppUser(
      name: json['name'] as String? ?? 'User',
      phone: json['phone'] as String? ?? '',
      role: parsedRole,
      assignedBusId: json['assignedBusId'] as String?,
      assignedBusNumber: json['assignedBusNumber'] as String?,
    );
  }
}
