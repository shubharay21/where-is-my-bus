import 'package:material_ui/material_ui.dart';

import '../../data/bus_routes_catalog.dart';
import '../../models/user_role.dart';
import '../../state/auth_controller.dart';

const Color _transitBlue = Color(0xFF1565C0);

/// Dual-role Sign In & Sign Up screen for both Passengers and Bus Drivers.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.auth});

  final AuthController auth;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  UserRole _role = UserRole.passenger;
  bool _isSignUp = false;
  bool _isLoading = false;
  String _selectedBusId = 'bus_45b';

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    String? err;
    if (_isSignUp) {
      err = await widget.auth.signUp(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        role: _role,
        assignedBusId: _selectedBusId,
      );
    } else {
      err = await widget.auth.login(
        email: _emailController.text,
        password: _passwordController.text,
        expectedRole: _role,
      );
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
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
                    size: 58,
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
                            onSelectionChanged: (set) {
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
                              decoration: const InputDecoration(
                                labelText: 'Full Name',
                                prefixIcon: Icon(Icons.person_outline),
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: 'Email',
                              hintText: _role == UserRole.passenger
                                  ? 'passenger@bus.in'
                                  : 'driver@bus.in',
                              prefixIcon: const Icon(Icons.email_outlined),
                              border: const OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _passwordController,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Password',
                              hintText: '123456',
                              prefixIcon: Icon(Icons.lock_outline),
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
                              items: BusRoutesCatalog.routes.map((r) {
                                return DropdownMenuItem(
                                  value: r.busId,
                                  child: Text('${r.busNumber} • ${r.origin}'),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedBusId = val);
                                }
                              },
                            ),
                          ],
                          if (_error != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _error!,
                              style: const TextStyle(
                                color: Colors.redAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _isLoading ? null : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: _transitBlue,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    _isSignUp
                                        ? 'SIGN UP AS ${_role.label.toUpperCase()}'
                                        : 'SIGN IN AS ${_role.label.toUpperCase()}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: _role == UserRole.passenger
                                ? widget.auth.loginDemoPassenger
                                : widget.auth.loginDemoDriver,
                            icon: const Icon(Icons.bolt),
                            label: Text(
                              _role == UserRole.passenger
                                  ? 'DEMO PASSENGER SIGN IN'
                                  : 'DEMO DRIVER SIGN IN',
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _isSignUp = !_isSignUp;
                                _error = null;
                              });
                            },
                            child: Text(
                              _isSignUp
                                  ? 'Already have an account? Sign In'
                                  : 'New here? Create an account',
                            ),
                          ),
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
