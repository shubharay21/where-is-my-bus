import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/src/models/user_role.dart';
import 'package:where_is_my_bus/src/state/auth_controller.dart';

void main() {
  group('AuthController', () {
    test('supports mobile OTP verification and demo sign in', () async {
      final auth = AuthController(firebaseUrl: '');
      expect(auth.isLoggedIn, isFalse);

      final sendErr = await auth.sendOtp('9988776655');
      expect(sendErr, isNull);
      final otp = auth.lastSentDemoOtp;
      expect(otp, isNotNull);
      expect(otp!.length, 6);

      final verifyErr = await auth.verifyOtpAndSignIn(
        rawPhone: '9988776655',
        otp: otp,
        role: UserRole.driver,
        name: 'Suman Driver',
        assignedBusId: 'bus_ac12',
      );
      expect(verifyErr, isNull);
      expect(auth.isLoggedIn, isTrue);
      expect(auth.currentUser?.role, UserRole.driver);
      expect(auth.currentUser?.assignedBusId, 'bus_ac12');

      auth.logout();
      auth.loginDemoPassenger();
      expect(auth.currentUser?.role, UserRole.passenger);
    });
  });
}
