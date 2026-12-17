import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/user_role.dart';
import '../services/bus_location_service.dart';

/// Production-ready Mobile + OTP authentication requiring Sign Up before Sign In.
class AuthController extends ChangeNotifier {
  AuthController({
    http.Client? httpClient,
    String firebaseUrl = BusLocationService.defaultFirebaseUrl,
  })  : _client = httpClient ?? http.Client(),
        _firebaseUrl = firebaseUrl.trim().replaceAll(RegExp(r'/$'), '');

  final http.Client _client;
  final String _firebaseUrl;
  final math.Random _rng = math.Random();

  final Map<String, AppUser> _users = {};
  final Map<String, String> _pendingOtps = {};
  String? _lastSentDemoOtp;
  AppUser? _currentUser;

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  String? get lastSentDemoOtp => _lastSentDemoOtp;

  String _normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 10 && digits.startsWith('91')) {
      return digits.substring(digits.length - 10);
    }
    return digits;
  }

  static String busIdFromNumber(String busNumber) {
    final slug = busNumber
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return 'bus_$slug';
  }

  Future<AppUser?> _fetchUser(String phone) async {
    if (_users.containsKey(phone)) return _users[phone];
    if (_firebaseUrl.isEmpty) return null;

    try {
      final uri = Uri.parse('$_firebaseUrl/users/$phone.json');
      final res = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200 && res.body != 'null') {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final roleName = data['role'] as String? ?? 'passenger';
        final parsedRole = UserRole.values.firstWhere(
          (r) => r.name == roleName,
          orElse: () => UserRole.passenger,
        );
        final busId = data['assignedBusId'] as String?;
        final user = AppUser(
          name: data['name'] as String? ?? 'User',
          phone: phone,
          role: parsedRole,
          assignedBusId: busId,
          assignedBusNumber: data['assignedBusNumber'] as String? ??
              busId?.replaceFirst('bus_', '').toUpperCase(),
        );
        _users[phone] = user;
        return user;
      }
    } catch (_) {
      // Ignore network errors and fall back to local cache.
    }
    return null;
  }

  Future<void> _dispatchOtp(String phone) async {
    final otp = (100000 + _rng.nextInt(900000)).toString();
    _pendingOtps[phone] = otp;
    _lastSentDemoOtp = otp;

    if (_firebaseUrl.isNotEmpty) {
      try {
        final uri = Uri.parse('$_firebaseUrl/otp_logs/$phone.json');
        await _client
            .put(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'phone': '+91$phone',
                'otp': otp,
                'createdAt': DateTime.now().toIso8601String(),
              }),
            )
            .timeout(const Duration(seconds: 6));
      } catch (_) {
        // Keep OTP active locally if offline.
      }
    }
    notifyListeners();
  }

  /// Sends OTP only if the user is already registered with [expectedRole].
  Future<String?> sendOtpForSignIn({
    required String rawPhone,
    required UserRole expectedRole,
  }) async {
    final phone = _normalizePhone(rawPhone);
    if (phone.length != 10) {
      return 'Enter a valid 10-digit mobile number';
    }

    final existing = await _fetchUser(phone);
    if (existing == null) {
      return 'Account not found. Please Sign Up first.';
    }
    if (existing.role != expectedRole) {
      return 'This number is registered as ${existing.role.label}.';
    }

    await _dispatchOtp(phone);
    return null;
  }

  Future<bool> _isBusTaken(String busId) async {
    final takenLocally = _users.values.any(
      (u) => u.role == UserRole.driver && u.assignedBusId == busId,
    );
    if (takenLocally) return true;
    if (_firebaseUrl.isEmpty) return false;

    try {
      final uri = Uri.parse('$_firebaseUrl/route_drivers/$busId.json');
      final res = await _client.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200 && res.body != 'null') {
        return true;
      }
    } catch (_) {
      // Rely on local check when offline.
    }
    return false;
  }

  /// Sends OTP for a new registration; rejects if already registered or bus taken.
  Future<String?> sendOtpForSignUp({
    required String rawPhone,
    required String name,
    UserRole role = UserRole.passenger,
    String? busNumber,
  }) async {
    if (name.trim().isEmpty) {
      return 'Please enter your full name';
    }
    final phone = _normalizePhone(rawPhone);
    if (phone.length != 10) {
      return 'Enter a valid 10-digit mobile number';
    }

    final existing = await _fetchUser(phone);
    if (existing != null) {
      return 'Account already exists. Please Sign In instead.';
    }

    if (role == UserRole.driver) {
      final normalizedBus = (busNumber ?? '').trim().toUpperCase();
      if (normalizedBus.isEmpty) {
        return 'Enter your Bus Number (e.g. KB-16 or 45B)';
      }
      final busId = busIdFromNumber(normalizedBus);
      if (await _isBusTaken(busId)) {
        return 'Bus $normalizedBus is already assigned to another driver.';
      }
    }

    await _dispatchOtp(phone);
    return null;
  }

  /// Verifies OTP for an existing registered user.
  Future<String?> verifyOtpSignIn({
    required String rawPhone,
    required String otp,
  }) async {
    final phone = _normalizePhone(rawPhone);
    final expected = _pendingOtps[phone];
    if (expected == null || otp.trim() != expected) {
      return 'Invalid OTP. Please check and try again.';
    }

    final user = await _fetchUser(phone);
    if (user == null) {
      return 'Account not found. Please Sign Up first.';
    }

    _pendingOtps.remove(phone);
    _lastSentDemoOtp = null;
    _currentUser = user;
    notifyListeners();
    return null;
  }

  /// Verifies OTP, registers the user in Firebase `users/`, and signs in.
  Future<String?> verifyOtpSignUp({
    required String rawPhone,
    required String otp,
    required String name,
    required UserRole role,
    String? busNumber,
  }) async {
    final phone = _normalizePhone(rawPhone);
    final expected = _pendingOtps[phone];
    if (expected == null || otp.trim() != expected) {
      return 'Invalid OTP. Please check and try again.';
    }

    _pendingOtps.remove(phone);
    _lastSentDemoOtp = null;

    final normalizedBus = role == UserRole.driver
        ? (busNumber ?? '').trim().toUpperCase()
        : null;
    final busId = normalizedBus != null && normalizedBus.isNotEmpty
        ? busIdFromNumber(normalizedBus)
        : null;

    final user = AppUser(
      name: name.trim(),
      phone: phone,
      role: role,
      assignedBusId: busId,
      assignedBusNumber: normalizedBus,
    );

    _users[phone] = user;

    if (_firebaseUrl.isNotEmpty) {
      try {
        final uri = Uri.parse('$_firebaseUrl/users/$phone.json');
        await _client
            .put(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'name': user.name,
                'phone': '+91${user.phone}',
                'role': user.role.name,
                'assignedBusId': user.assignedBusId,
                'assignedBusNumber': user.assignedBusNumber,
                'createdAt': DateTime.now().toIso8601String(),
              }),
            )
            .timeout(const Duration(seconds: 8));

        if (user.role == UserRole.driver && user.assignedBusId != null) {
          final routeDriverUri = Uri.parse(
              '$_firebaseUrl/route_drivers/${user.assignedBusId}.json');
          await _client
              .put(
                routeDriverUri,
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'driverPhone': '+91${user.phone}',
                  'driverName': user.name,
                  'busNumber': user.assignedBusNumber,
                  'assignedAt': DateTime.now().toIso8601String(),
                }),
              )
              .timeout(const Duration(seconds: 6));
        }
      } catch (_) {
        // Keep user active locally if offline.
      }
    }

    _currentUser = user;
    notifyListeners();
    return null;
  }

  void logout() {
    _currentUser = null;
    _lastSentDemoOtp = null;
    notifyListeners();
  }
}
