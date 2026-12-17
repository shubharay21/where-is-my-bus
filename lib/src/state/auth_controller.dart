import 'package:material_ui/material_ui.dart';

import '../models/user_role.dart';

/// Dual-role authentication controller supporting both Passengers and Bus Drivers.
class AuthController extends ChangeNotifier {
  final Map<String, ({String password, AppUser user})> _accounts = {
    'passenger@bus.in': (
      password: '123456',
      user: const AppUser(
        name: 'Shubhadeep (Passenger)',
        email: 'passenger@bus.in',
        role: UserRole.passenger,
      ),
    ),
    'driver@bus.in': (
      password: '123456',
      user: const AppUser(
        name: 'Ramesh Kumar (Driver)',
        email: 'driver@bus.in',
        role: UserRole.driver,
        assignedBusId: 'bus_45b',
      ),
    ),
  };

  AppUser? _currentUser;

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  void loginDemoPassenger() {
    _currentUser = _accounts['passenger@bus.in']!.user;
    notifyListeners();
  }

  void loginDemoDriver() {
    _currentUser = _accounts['driver@bus.in']!.user;
    notifyListeners();
  }

  String? login({
    required String email,
    required String password,
    required UserRole expectedRole,
  }) {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || password.isEmpty) {
      return 'Please enter email and password';
    }
    final record = _accounts[normalized];
    if (record == null || record.password != password) {
      return 'Invalid credentials (try Demo Sign In below)';
    }
    if (record.user.role != expectedRole) {
      return 'This account is registered as ${record.user.role.label}';
    }
    _currentUser = record.user;
    notifyListeners();
    return null;
  }

  String? signUp({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String? assignedBusId,
  }) {
    final normalized = email.trim().toLowerCase();
    if (name.trim().isEmpty || normalized.isEmpty || password.length < 4) {
      return 'Fill all fields (password min 4 chars)';
    }
    if (_accounts.containsKey(normalized)) {
      return 'An account with this email already exists';
    }

    final user = AppUser(
      name: name.trim(),
      email: normalized,
      role: role,
      assignedBusId: role == UserRole.driver ? (assignedBusId ?? 'bus_45b') : null,
    );
    _accounts[normalized] = (password: password, user: user);
    _currentUser = user;
    notifyListeners();
    return null;
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }
}
