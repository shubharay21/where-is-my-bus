import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/user_role.dart';
import '../services/bus_location_service.dart';

/// Dual-role authentication controller backed by free Firebase RTDB `users/` node.
class AuthController extends ChangeNotifier {
  AuthController({
    http.Client? httpClient,
    String firebaseUrl = BusLocationService.defaultFirebaseUrl,
  })  : _client = httpClient ?? http.Client(),
        _firebaseUrl = firebaseUrl.trim().replaceAll(RegExp(r'/$'), '');

  final http.Client _client;
  final String _firebaseUrl;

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

  String _emailKey(String email) =>
      email.trim().toLowerCase().replaceAll(RegExp(r'[.#$\[\]/]'), '_');

  Future<String?> login({
    required String email,
    required String password,
    required UserRole expectedRole,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || password.isEmpty) {
      return 'Please enter email and password';
    }

    var record = _accounts[normalized];

    // Check Firebase RTDB `users/` node if not in local demo cache.
    if (record == null && _firebaseUrl.isNotEmpty) {
      try {
        final key = _emailKey(normalized);
        final uri = Uri.parse('$_firebaseUrl/users/$key.json');
        final res = await _client.get(uri).timeout(const Duration(seconds: 8));
        if (res.statusCode == 200 && res.body != 'null') {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final roleName = data['role'] as String? ?? 'passenger';
          final role = UserRole.values.firstWhere(
            (r) => r.name == roleName,
            orElse: () => UserRole.passenger,
          );
          record = (
            password: data['password'] as String? ?? '',
            user: AppUser(
              name: data['name'] as String? ?? 'User',
              email: normalized,
              role: role,
              assignedBusId: data['assignedBusId'] as String?,
            ),
          );
          _accounts[normalized] = record;
        }
      } catch (_) {
        return 'Network error while checking account';
      }
    }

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

  Future<String?> signUp({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String? assignedBusId,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (name.trim().isEmpty || normalized.isEmpty || password.length < 4) {
      return 'Fill all fields (password min 4 chars)';
    }
    if (_accounts.containsKey(normalized)) {
      return 'An account with this email already exists';
    }

    final busId = role == UserRole.driver ? (assignedBusId ?? 'bus_45b') : null;
    final user = AppUser(
      name: name.trim(),
      email: normalized,
      role: role,
      assignedBusId: busId,
    );

    if (_firebaseUrl.isNotEmpty) {
      try {
        final key = _emailKey(normalized);
        final uri = Uri.parse('$_firebaseUrl/users/$key.json');
        await _client
            .put(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'name': user.name,
                'email': user.email,
                'password': password,
                'role': user.role.name,
                'assignedBusId': user.assignedBusId,
                'createdAt': DateTime.now().toIso8601String(),
              }),
            )
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        // Still allow local sign-up if offline.
      }
    }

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
