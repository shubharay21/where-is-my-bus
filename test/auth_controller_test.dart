import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/src/models/user_role.dart';
import 'package:where_is_my_bus/src/state/auth_controller.dart';

void main() {
  group('AuthController', () {
    test('rejects Sign In before Sign Up, then allows Sign Up and Sign In',
        () async {
      final auth = AuthController(firebaseUrl: '');
      expect(auth.isLoggedIn, isFalse);

      final preSignInErr = await auth.sendOtpForSignIn(
        rawPhone: '9988776655',
        expectedRole: UserRole.passenger,
      );
      expect(preSignInErr, contains('Please Sign Up first'));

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

      auth.logout();

      final signInOtpErr = await auth.sendOtpForSignIn(
        rawPhone: '9988776655',
        expectedRole: UserRole.passenger,
      );
      expect(signInOtpErr, isNull);

      final verifyInErr = await auth.verifyOtpSignIn(
        rawPhone: '9988776655',
        otp: auth.lastSentDemoOtp!,
      );
      expect(verifyInErr, isNull);
      expect(auth.isLoggedIn, isTrue);
    });

    test('allows multiple drivers on the same route with unique live bus IDs',
        () async {
      final auth = AuthController(firebaseUrl: '');

      // Driver 1 signs up for Newtown-Kolkata Station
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
      expect(auth.currentUser?.assignedBusNumber, 'Newtown-Kolkata Station');
      auth.logout();

      // Driver 2 also signs up for Newtown-Kolkata Station -> allowed with unique busId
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
      expect(auth.currentUser?.assignedBusNumber, 'Newtown-Kolkata Station');
      expect(busId2, isNot(equals(busId1)));
    });
  });
}
