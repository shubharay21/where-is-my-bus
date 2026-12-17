import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../models/user_role.dart';
import '../services/bus_location_service.dart';

/// Dual-role Mobile + OTP authentication backed by Firebase RTDB `users/` node.
class AuthController extends ChangeNotifier {
  AuthController({
    http.Client? httpClient,
    String firebaseUrl = BusLocationService.defaultFirebaseUrl,
  })  : _client = httpClient ?? http.Client(),
        _firebaseUrl = firebaseUrl.trim().replaceAll(RegExp(r'/$'), '');

  final http.Client _client;
  final String _firebaseUrl;
  final math.Random _rng = math.Random();

  final Map<String, AppUser> _users = {
    '9876543210': const AppUser(
      name: 'Shubhadeep (Passenger)',
      phone: '9876543210',
      role: UserRole.passenger,
    ),
    '9123456780': const AppUser(
      name: 'Ramesh Kumar (Driver)',
      phone: '9123456780',
      role: UserRole.driver,
      assignedBusId: 'bus_45b',
    ),
  };

  final Map<String, String> _pendingOtps = {};
  String? _lastSentDemoOtp;
  AppUser? _currentUser;

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  String? get lastSentDemoOtp => _lastSentDemoOtp;

  void loginDemoPassenger() {
    _currentUser = _users['9876543210'];
    notifyListeners();
  }

  void loginDemoDriver() {
    _currentUser = _users['9123456780'];
    notifyListeners();
  }

  String _normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 10 && digits.startsWith('91')) {
      return digits.substring(digits.length - 10);
    }
    return digits;
  }

  /// Generates and dispatches a 6-digit OTP for [rawPhone].
  /// Returns null on success or a validation error message.
  Future<String?> sendOtp(String rawPhone) async {
    final phone = _normalizePhone(rawPhone);
    if (phone.length != 10) {
      return 'Enter a valid 10-digit mobile number';
    }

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
        // Keep local OTP active even if offline.
      }
    }

    notifyListeners();
    return null;
  }

  /// Verifies the 6-digit [otp] and signs in (or registers) the user in `users/`.
  Future<String?> verifyOtpAndSignIn({
    required String rawPhone,
    required String otp,
    required UserRole role,
    String? name,
    String? assignedBusId,
  }) async {
    final phone = _normalizePhone(rawPhone);
    if (phone.length != 10) {
      return 'Enter a valid 10-digit mobile number';
    }

    final expected = _pendingOtps[phone];
    if (expected == null || otp.trim() != expected) {
      return 'Invalid OTP. Please check and try again.';
    }

    _pendingOtps.remove(phone);
    _lastSentDemoOtp = null;

    var existing = _users[phone];
    if (existing == null && _firebaseUrl.isNotEmpty) {
      try {
        final uri = Uri.parse('$_firebaseUrl/users/$phone.json');
        final res = await _client.get(uri).timeout(const Duration(seconds: 8));
        if (res.statusCode == 200 && res.body != 'null') {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final roleName = data['role'] as String? ?? role.name;
          final parsedRole = UserRole.values.firstWhere(
            (r) => r.name == roleName,
            orElse: () => role,
          );
          existing = AppUser(
            name: data['name'] as String? ?? 'User',
            phone: phone,
            role: parsedRole,
            assignedBusId: data['assignedBusId'] as String?,
          );
        }
      } catch (_) {
        // Fallback to creating user locally.
      }
    }

    final user = existing ??
        AppUser(
          name: (name?.trim().isNotEmpty ?? false)
              ? name!.trim()
              : (role == UserRole.driver ? 'Driver $phone' : 'User $phone'),
          phone: phone,
          role: role,
          assignedBusId:
              role == UserRole.driver ? (assignedBusId ?? 'bus_45b') : null,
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
                'lastLoginAt': DateTime.now().toIso8601String(),
              }),
            )
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        // Keep session active even if offline.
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
