import 'package:material_ui/material_ui.dart';

import '../../models/user_role.dart';
import '../../state/auth_controller.dart';
import '../../state/routes_controller.dart';

const Color _transitBlue = Color(0xFF1565C0);

/// Dual-role Mobile + OTP Sign In & Sign Up screen (requires Sign Up first).
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.auth,
    required this.routesController,
  });

  final AuthController auth;
  final RoutesController routesController;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  UserRole _role = UserRole.passenger;
  bool _isSignUp = false;
  bool _otpSent = false;
  bool _isLoading = false;
  late String _selectedBusId;

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedBusId = widget.routesController.routes.first.busId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final String? err;
    if (_isSignUp) {
      err = await widget.auth.sendOtpForSignUp(
        rawPhone: _phoneController.text,
        name: _nameController.text,
        role: _role,
        assignedBusId: _selectedBusId,
      );
    } else {
      err = await widget.auth.sendOtpForSignIn(
        rawPhone: _phoneController.text,
        expectedRole: _role,
      );
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (err != null) {
        _error = err;
      } else {
        _otpSent = true;
      }
    });
  }

  Future<void> _verifyOtp() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final String? err;
    if (_isSignUp) {
      err = await widget.auth.verifyOtpSignUp(
        rawPhone: _phoneController.text,
        otp: _otpController.text,
        name: _nameController.text,
        role: _role,
        assignedBusId: _selectedBusId,
      );
    } else {
      err = await widget.auth.verifyOtpSignIn(
        rawPhone: _phoneController.text,
        otp: _otpController.text,
      );
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _error = err;
    });
  }

  void _switchMode(bool signUp) {
    setState(() {
      _isSignUp = signUp;
      _otpSent = false;
      _otpController.clear();
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final routes = widget.routesController.routes;

    return Scaffold(
      backgroundColor: _transitBlue,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.directions_bus_filled,
                    size: 56,
                    color: Colors.amberAccent,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Where Is My Bus',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Live Driver GPS • Real-Time Bus Tracking',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    color: Colors.white,
                    elevation: 6,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Sign In vs Sign Up mode tabs
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton(
                                  onPressed:
                                      _isSignUp ? () => _switchMode(false) : null,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: _transitBlue,
                                    disabledBackgroundColor: _transitBlue,
                                    disabledForegroundColor: Colors.white,
                                  ),
                                  child: const Text('Sign In'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton(
                                  onPressed:
                                      _isSignUp ? null : () => _switchMode(true),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: _transitBlue,
                                    disabledBackgroundColor: _transitBlue,
                                    disabledForegroundColor: Colors.white,
                                  ),
                                  child: const Text('Sign Up'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SegmentedButton<UserRole>(
                            segments: const [
                              ButtonSegment(
                                value: UserRole.passenger,
                                icon: Icon(Icons.person),
                                label: Text('Passenger'),
                              ),
                              ButtonSegment(
                                value: UserRole.driver,
                                icon: Icon(Icons.drive_eta),
                                label: Text('Bus Driver'),
                              ),
                            ],
                            selected: {_role},
                            onSelectionChanged: _otpSent
                                ? null
                                : (set) {
                                    setState(() {
                                      _role = set.first;
                                      _error = null;
                                    });
                                  },
                          ),
                          const SizedBox(height: 16),
                          if (_isSignUp) ...[
                            TextField(
                              controller: _nameController,
                              enabled: !_otpSent,
                              decoration: const InputDecoration(
                                labelText: 'Full Name',
                                prefixIcon: Icon(Icons.person_outline),
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextField(
                            controller: _phoneController,
                            enabled: !_otpSent,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Mobile Number',
                              prefixText: '+91 ',
                              hintText: '9876543210',
                              prefixIcon: Icon(Icons.phone_android),
                              border: OutlineInputBorder(),
                            ),
                          ),
                          if (_isSignUp && _role == UserRole.driver) ...[
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedBusId,
                              decoration: const InputDecoration(
                                labelText: 'Assigned Bus Route',
                                border: OutlineInputBorder(),
                              ),
                              items: routes.map((r) {
                                return DropdownMenuItem(
                                  value: r.busId,
                                  child: Text('${r.busNumber} • ${r.origin}'),
                                );
                              }).toList(),
                              onChanged: _otpSent
                                  ? null
                                  : (val) {
                                      if (val != null) {
                                        setState(() => _selectedBusId = val);
                                      }
                                    },
                            ),
                          ],
                          if (_otpSent) ...[
                            const SizedBox(height: 12),
                            if (widget.auth.lastSentDemoOtp != null)
                              Container(
                                padding: const EdgeInsets.all(10),
                                margin: const EdgeInsets.only(bottom: 10),
                                decoration: BoxDecoration(
                                  color: Colors.green.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'OTP: ${widget.auth.lastSentDemoOtp}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.green.shade800,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            TextField(
                              controller: _otpController,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              decoration: const InputDecoration(
                                labelText: 'Enter 6-Digit OTP',
                                prefixIcon: Icon(Icons.sms_outlined),
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ],
                          if (_error != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _error!,
                              style: const TextStyle(
                                color: Colors.redAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          if (!_otpSent)
                            FilledButton(
                              onPressed: _isLoading ? null : _sendOtp,
                              style: FilledButton.styleFrom(
                                backgroundColor: _transitBlue,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: Text(
                                _isLoading
                                    ? 'SENDING OTP...'
                                    : (_isSignUp
                                        ? 'SEND OTP TO SIGN UP'
                                        : 'SEND OTP TO SIGN IN'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          else ...[
                            FilledButton(
                              onPressed: _isLoading ? null : _verifyOtp,
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.green.shade700,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: Text(
                                _isLoading
                                    ? 'VERIFYING...'
                                    : (_isSignUp
                                        ? 'VERIFY & CREATE ACCOUNT'
                                        : 'VERIFY & SIGN IN'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _otpSent = false;
                                  _otpController.clear();
                                  _error = null;
                                });
                              },
                              child: const Text('Change Mobile Number'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
