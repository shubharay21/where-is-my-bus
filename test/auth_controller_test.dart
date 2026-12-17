import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/src/models/user_role.dart';
import 'package:where_is_my_bus/src/state/auth_controller.dart';

void main() {
  group('AuthController', () {
    test('supports passenger and driver sign in and sign up', () async {
      final auth = AuthController(firebaseUrl: '');
      expect(auth.isLoggedIn, isFalse);

      auth.loginDemoPassenger();
      expect(auth.currentUser?.role, UserRole.passenger);

      auth.logout();
      auth.loginDemoDriver();
      expect(auth.currentUser?.role, UserRole.driver);
      expect(auth.currentUser?.assignedBusId, 'bus_45b');

      auth.logout();
      final err = await auth.signUp(
        name: 'New Driver',
        email: 'newdriver@bus.in',
        password: 'password',
        role: UserRole.driver,
        assignedBusId: 'bus_ac12',
      );
      expect(err, isNull);
      expect(auth.currentUser?.assignedBusId, 'bus_ac12');
    });
  });
}
