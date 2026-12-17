import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:where_is_my_bus/src/models/user_role.dart';
import 'package:where_is_my_bus/src/state/auth_controller.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AuthController', () {
    test('validates name, phone, bus route, and OTP', () {
      expect(AuthController.validateName(''), isNotNull);
      expect(AuthController.validateName('A'), isNotNull);
      expect(AuthController.validateName('123'), isNotNull);
      expect(AuthController.validateName('Sanjoy'), isNull);

      expect(AuthController.validatePhone('12345'), isNotNull);
      expect(AuthController.validatePhone('1234567890'), isNotNull);
      expect(AuthController.validatePhone('9876543210'), isNull);

      expect(AuthController.validateBusRoute(''), isNotNull);
      expect(AuthController.validateBusRoute('AB'), isNotNull);
      expect(AuthController.validateBusRoute('Newtown-Kolkata Station'), isNull);

      expect(AuthController.validateOtp('123'), isNotNull);
      expect(AuthController.validateOtp('123456'), isNull);
    });

    test('persists login session across app restarts until logout', () async {
      final auth1 = AuthController(firebaseUrl: '');
      await auth1.restoreSession();
      expect(auth1.isLoggedIn, isFalse);

      await auth1.sendOtpForSignUp(
        rawPhone: '9876543210',
        name: 'Shubhadeep',
        role: UserRole.passenger,
      );
      await auth1.verifyOtpSignUp(
        rawPhone: '9876543210',
        otp: auth1.lastSentDemoOtp!,
        name: 'Shubhadeep',
        role: UserRole.passenger,
      );
      expect(auth1.isLoggedIn, isTrue);

      // Simulate app restart with a fresh AuthController
      final auth2 = AuthController(firebaseUrl: '');
      await auth2.restoreSession();
      expect(auth2.isLoggedIn, isTrue);
      expect(auth2.currentUser?.phone, '9876543210');

      await auth2.logout();
      final auth3 = AuthController(firebaseUrl: '');
      await auth3.restoreSession();
      expect(auth3.isLoggedIn, isFalse);
    });

    test('allows multiple drivers on the same route with unique live bus IDs',
        () async {
      final auth = AuthController(firebaseUrl: '');

      await auth.sendOtpForSignUp(
        rawPhone: '9111111111',
        name: 'Sanjoy',
        role: UserRole.driver,
        busNumber: 'Newtown-Kolkata Station',
      );
      await auth.verifyOtpSignUp(
        rawPhone: '9111111111',
        otp: auth.lastSentDemoOtp!,
        name: 'Sanjoy',
        role: UserRole.driver,
        busNumber: 'Newtown-Kolkata Station',
      );
      final busId1 = auth.currentUser?.assignedBusId;
      await auth.logout();

      final err = await auth.sendOtpForSignUp(
        rawPhone: '9222222222',
        name: 'Ramesh',
        role: UserRole.driver,
        busNumber: 'Newtown-Kolkata Station',
      );
      expect(err, isNull);
      await auth.verifyOtpSignUp(
        rawPhone: '9222222222',
        otp: auth.lastSentDemoOtp!,
        name: 'Ramesh',
        role: UserRole.driver,
        busNumber: 'Newtown-Kolkata Station',
      );
      final busId2 = auth.currentUser?.assignedBusId;
      expect(busId2, isNot(equals(busId1)));
    });
  });
}
