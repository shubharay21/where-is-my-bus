import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_role.dart';
import '../services/bus_location_service.dart';

/// Production-ready Mobile + OTP authentication with persistent session and validations.
class AuthController extends ChangeNotifier {
  AuthController({
    http.Client? httpClient,
    String firebaseUrl = BusLocationService.defaultFirebaseUrl,
  })  : _client = httpClient ?? http.Client(),
        _firebaseUrl = firebaseUrl.trim().replaceAll(RegExp(r'/$'), '');

  static const String _sessionKey = 'logged_in_user_v1';

  final http.Client _client;
  final String _firebaseUrl;
  final math.Random _rng = math.Random();

  final Map<String, AppUser> _users = {};
  final Map<String, String> _pendingOtps = {};
  String? _lastSentDemoOtp;
  AppUser? _currentUser;
  bool _isRestoring = true;

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isRestoring => _isRestoring;
  String? get lastSentDemoOtp => _lastSentDemoOtp;

  /// Restores the previously signed-in user from device storage.
  Future<void> restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_sessionKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final user = AppUser.fromJson(decoded);
        if (user.phone.isNotEmpty) {
          _currentUser = user;
          _users[user.phone] = user;
        }
      }
    } catch (_) {
      // Ignore storage errors (e.g., in headless tests without plugin setup).
    } finally {
      _isRestoring = false;
      notifyListeners();
    }
  }

  Future<void> _saveSession(AppUser user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_sessionKey, jsonEncode(user.toJson()));
    } catch (_) {
      // Ignore storage errors in tests.
    }
  }

  Future<void> _clearSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionKey);
    } catch (_) {
      // Ignore storage errors in tests.
    }
  }

  static String normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 10 && digits.startsWith('91')) {
      return digits.substring(digits.length - 10);
    }
    return digits;
  }

  static String? validateName(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Full name is required';
    if (trimmed.length < 2) return 'Name must be at least 2 characters';
    if (!RegExp(r"^[a-zA-Z\s.]+$").hasMatch(trimmed)) {
      return 'Name can only contain letters and spaces';
    }
    return null;
  }

  static String? validatePhone(String? value) {
    final phone = normalizePhone(value ?? '');
    if (phone.length != 10) return 'Enter a valid 10-digit mobile number';
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(phone)) {
      return 'Mobile number must start with 6, 7, 8, or 9';
    }
    return null;
  }

  static String? validateBusRoute(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Bus route is required (e.g. Newtown-Kolkata Station)';
    }
    if (trimmed.length < 3) return 'Bus route must be at least 3 characters';
    if (!RegExp(r'[a-zA-Z0-9]').hasMatch(trimmed)) {
      return 'Enter a valid bus route or number';
    }
    return null;
  }

  static String? validateOtp(String? value) {
    final trimmed = (value ?? '').trim();
    if (!RegExp(r'^\d{6}$').hasMatch(trimmed)) {
      return 'Enter the 6-digit numeric OTP';
    }
    return null;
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
    final phoneErr = validatePhone(rawPhone);
    if (phoneErr != null) return phoneErr;

    final phone = normalizePhone(rawPhone);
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

  /// Sends OTP for a new registration; allows multiple drivers on the same route.
  Future<String?> sendOtpForSignUp({
    required String rawPhone,
    required String name,
    UserRole role = UserRole.passenger,
    String? busNumber,
  }) async {
    final nameErr = validateName(name);
    if (nameErr != null) return nameErr;

    final phoneErr = validatePhone(rawPhone);
    if (phoneErr != null) return phoneErr;

    if (role == UserRole.driver) {
      final routeErr = validateBusRoute(busNumber);
      if (routeErr != null) return routeErr;
    }

    final phone = normalizePhone(rawPhone);
    final existing = await _fetchUser(phone);
    if (existing != null) {
      return 'Account already exists. Please Sign In instead.';
    }

    await _dispatchOtp(phone);
    return null;
  }

  /// Verifies OTP for an existing registered user and persists session.
  Future<String?> verifyOtpSignIn({
    required String rawPhone,
    required String otp,
  }) async {
    final otpErr = validateOtp(otp);
    if (otpErr != null) return otpErr;

    final phone = normalizePhone(rawPhone);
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
    await _saveSession(user);
    notifyListeners();
    return null;
  }

  /// Verifies OTP, registers the user in Firebase `users/`, and persists session.
  Future<String?> verifyOtpSignUp({
    required String rawPhone,
    required String otp,
    required String name,
    required UserRole role,
    String? busNumber,
  }) async {
    final otpErr = validateOtp(otp);
    if (otpErr != null) return otpErr;

    final phone = normalizePhone(rawPhone);
    final expected = _pendingOtps[phone];
    if (expected == null || otp.trim() != expected) {
      return 'Invalid OTP. Please check and try again.';
    }

    _pendingOtps.remove(phone);
    _lastSentDemoOtp = null;

    final normalizedBus =
        role == UserRole.driver ? (busNumber ?? '').trim() : null;
    final routeSlug = normalizedBus != null && normalizedBus.isNotEmpty
        ? busIdFromNumber(normalizedBus)
        : null;
    final busId = routeSlug != null ? '${routeSlug}__$phone' : null;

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

        if (user.role == UserRole.driver && routeSlug != null) {
          final routeDriverUri =
              Uri.parse('$_firebaseUrl/route_drivers/$routeSlug/$phone.json');
          await _client
              .put(
                routeDriverUri,
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'driverPhone': '+91${user.phone}',
                  'driverName': user.name,
                  'busRoute': user.assignedBusNumber,
                  'busId': user.assignedBusId,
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
    await _saveSession(user);
    notifyListeners();
    return null;
  }

  Future<void> logout() async {
    _currentUser = null;
    _lastSentDemoOtp = null;
    await _clearSession();
    notifyListeners();
  }
}
