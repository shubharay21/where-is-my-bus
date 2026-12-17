import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/src/models/user_role.dart';
import 'package:where_is_my_bus/src/state/auth_controller.dart';

void main() {
  group('AuthController', () {
    test('rejects Sign In before Sign Up, then allows Sign Up and Sign In',
        () async {
      final auth = AuthController(firebaseUrl: '');
      expect(auth.isLoggedIn, isFalse);

      // Sign In before Sign Up must fail
      final preSignInErr = await auth.sendOtpForSignIn(
        rawPhone: '9988776655',
        expectedRole: UserRole.passenger,
      );
      expect(preSignInErr, contains('Please Sign Up first'));

      // Sign Up flow
      final signUpOtpErr = await auth.sendOtpForSignUp(
        rawPhone: '9988776655',
        name: 'Shubhadeep',
      );
      expect(signUpOtpErr, isNull);
      final signUpOtp = auth.lastSentDemoOtp!;

      final verifyUpErr = await auth.verifyOtpSignUp(
        rawPhone: '9988776655',
        otp: signUpOtp,
        name: 'Shubhadeep',
        role: UserRole.passenger,
      );
      expect(verifyUpErr, isNull);
      expect(auth.isLoggedIn, isTrue);
      expect(auth.currentUser?.name, 'Shubhadeep');

      // Logout and Sign In as registered user
      auth.logout();
      expect(auth.isLoggedIn, isFalse);

      final signInOtpErr = await auth.sendOtpForSignIn(
        rawPhone: '9988776655',
        expectedRole: UserRole.passenger,
      );
      expect(signInOtpErr, isNull);
      final signInOtp = auth.lastSentDemoOtp!;

      final verifyInErr = await auth.verifyOtpSignIn(
        rawPhone: '9988776655',
        otp: signInOtp,
      );
      expect(verifyInErr, isNull);
      expect(auth.isLoggedIn, isTrue);
    });

    test('prevents two drivers from claiming the same bus route', () async {
      final auth = AuthController(firebaseUrl: '');

      // Driver 1 signs up for bus_45b
      await auth.sendOtpForSignUp(
        rawPhone: '9111111111',
        name: 'Driver One',
        role: UserRole.driver,
        assignedBusId: 'bus_45b',
      );
      await auth.verifyOtpSignUp(
        rawPhone: '9111111111',
        otp: auth.lastSentDemoOtp!,
        name: 'Driver One',
        role: UserRole.driver,
        assignedBusId: 'bus_45b',
      );
      auth.logout();

      // Driver 2 tries to sign up for the same bus_45b -> rejected
      final err = await auth.sendOtpForSignUp(
        rawPhone: '9222222222',
        name: 'Driver Two',
        role: UserRole.driver,
        assignedBusId: 'bus_45b',
      );
      expect(err, contains('already assigned to another driver'));
    });
  });
}
