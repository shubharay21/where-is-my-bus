import 'package:material_ui/material_ui.dart';

import '../models/user_role.dart';
import '../presentation/screens/auth_screen.dart';
import '../presentation/screens/driver_dashboard_screen.dart';
import '../presentation/screens/passenger_home_screen.dart';
import '../services/bus_location_service.dart';
import '../state/auth_controller.dart';

/// Root widget for Where Is My Bus routing between Auth, Passenger, and Driver views.
class WhereIsMyBusApp extends StatefulWidget {
  const WhereIsMyBusApp({super.key});

  @override
  State<WhereIsMyBusApp> createState() => _WhereIsMyBusAppState();
}

class _WhereIsMyBusAppState extends State<WhereIsMyBusApp> {
  final AuthController _auth = AuthController();
  final BusLocationService _locationService = BusLocationService();

  @override
  void initState() {
    super.initState();
    _auth.restoreSession();
  }

  @override
  void dispose() {
    _auth.dispose();
    _locationService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Where Is My Bus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1565C0),
        useMaterial3: true,
      ),
      home: ListenableBuilder(
        listenable: _auth,
        builder: (context, _) {
          if (_auth.isRestoring) {
            return const Scaffold(
              backgroundColor: Color(0xFF1565C0),
              body: Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            );
          }

          final user = _auth.currentUser;
          if (user == null) {
            return AuthScreen(auth: _auth);
          }
          if (user.role == UserRole.driver) {
            return DriverDashboardScreen(
              auth: _auth,
              locationService: _locationService,
            );
          }
          return PassengerHomeScreen(
            auth: _auth,
            locationService: _locationService,
          );
        },
      ),
    );
  }
}
