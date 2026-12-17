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

    test('prevents two drivers from claiming the same bus number', () async {
      final auth = AuthController(firebaseUrl: '');

      await auth.sendOtpForSignUp(
        rawPhone: '9111111111',
        name: 'Driver One',
        role: UserRole.driver,
        busNumber: 'KB-16',
      );
      await auth.verifyOtpSignUp(
        rawPhone: '9111111111',
        otp: auth.lastSentDemoOtp!,
        name: 'Driver One',
        role: UserRole.driver,
        busNumber: 'KB-16',
      );
      auth.logout();

      final err = await auth.sendOtpForSignUp(
        rawPhone: '9222222222',
        name: 'Driver Two',
        role: UserRole.driver,
        busNumber: 'KB-16',
      );
      expect(err, contains('already assigned to another driver'));
    });
  });
}
